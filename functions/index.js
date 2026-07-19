// functions/index.js  — no payment logic
// Deploy: firebase deploy --only functions

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const fetch = require('node-fetch');

admin.initializeApp();
const db = admin.firestore();

// ─── AI Assistant proxy ───────────────────────────────────────────────────

exports.aiAssistant = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  if (req.method === 'OPTIONS') {
    res.set('Access-Control-Allow-Methods', 'POST');
    res.set('Access-Control-Allow-Headers', 'Content-Type');
    return res.status(204).send('');
  }

  const { messages, category, systemPrompt } = req.body;
  const apiKey = process.env.ANTHROPIC_API_KEY;
  if (!apiKey) return res.status(500).json({ error: 'API key not configured' });

  try {
    const response = await fetch('https://api.anthropic.com/v1/messages', {
      method: 'POST',
      headers: {
        'Content-Type':      'application/json',
        'x-api-key':         apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: JSON.stringify({
        model:      'claude-haiku-4-5-20251001',
        max_tokens: 400,
        system:     systemPrompt ||
          `You are a helpful assistant in the Find My Helper app. ` +
          `The user needs help related to: ${category}. ` +
          `Give clear, safe, practical guidance in 3–5 sentences.`,
        messages: messages || [],
      }),
    });
    const data = await response.json();
    const reply = data?.content?.[0]?.text ?? 'Sorry, no response.';
    return res.json({ reply });
  } catch (err) {
    console.error('AI error:', err);
    return res.status(500).json({ error: 'AI request failed' });
  }
});

// ─── Recalculate helper avg rating after a new review ─────────────────────
// Reads from the ratingBreakdown map for accuracy — no scan of all reviews.

exports.recalculateHelperRating = functions.firestore
  .document('reviews/{reviewId}')
  .onCreate(async (snap) => {
    const { helperId } = snap.data();

    const helperDoc = await db.collection('helpers').doc(helperId).get();
    const breakdown = helperDoc.data()?.ratingBreakdown ?? {};

    let total = 0, count = 0;
    for (let star = 1; star <= 5; star++) {
      const n = breakdown[star.toString()] ?? 0;
      total += star * n;
      count += n;
    }

    const avg = count === 0 ? 0 : Math.round((total / count) * 10) / 10;

    return db.collection('helpers').doc(helperId).update({ rating: avg });
  });

// ─── Notify user when booking status changes ──────────────────────────────

exports.onBookingStatusChange = functions.firestore
  .document('bookings/{bookingId}')
  .onUpdate(async (change) => {
    const before = change.before.data();
    const after  = change.after.data();
    if (before.status === after.status) return null;

    const messages = {
      accepted:   { title: 'Booking Accepted!',     body: `${after.helperName} accepted your booking.` },
      rejected:   { title: 'Booking Declined',       body: `${after.helperName} could not take this job.` },
      inProgress: { title: 'Helper is on the way!',  body: 'Your helper has started heading to you.' },
      completed:  { title: 'Job Done! Rate your experience', body: `How was ${after.helperName}? Leave a review.` },
      cancelled:  { title: 'Booking Cancelled',      body: 'Your booking was cancelled.' },
    };

    const msg = messages[after.status];
    if (!msg) return null;

    const userDoc = await db.collection('users').doc(after.userId).get();
    const token   = userDoc.data()?.fcmToken;
    if (!token) return null;

    return admin.messaging().send({
      token,
      notification: msg,
      data: {
        bookingId:  change.after.id,
        status:     after.status,
        // Deep-link to review screen when job is completed
        route:      after.status === 'completed' ? `/review?bookingId=${change.after.id}` : '',
      },
    });
  });

// ─── Notify on new chat message ───────────────────────────────────────────

exports.onNewMessage = functions.firestore
  .document('chats/{chatId}/messages/{messageId}')
  .onCreate(async (snap) => {
    const { chatId, senderId, content } = snap.data();

    const chatDoc = await db.collection('chats').doc(chatId).get();
    const participants = chatDoc.data()?.participants ?? [];
    const recipientId  = participants.find(id => id !== senderId);
    if (!recipientId) return null;

    const [senderDoc, recipientDoc] = await Promise.all([
      db.collection('users').doc(senderId).get(),
      db.collection('users').doc(recipientId).get(),
    ]);

    const senderName = senderDoc.data()?.name ?? 'Someone';
    const token      = recipientDoc.data()?.fcmToken;
    if (!token) return null;

    return admin.messaging().send({
      token,
      notification: { title: senderName, body: content.substring(0, 100) },
      data: { chatId, type: 'message' },
    });
  });
