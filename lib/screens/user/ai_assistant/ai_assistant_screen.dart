import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/services.dart';

class _ChatMsg {
  final String text;
  final bool isUser;
  final List<Map<String, dynamic>>? helpers; // nearby helpers (AI suggest)
  _ChatMsg(this.text, this.isUser, {this.helpers});
}

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() =>
      _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  static const Color kGreen = AppColors.primary;

  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _ai = AiAssistantService();

  final List<_ChatMsg> _messages = [];
  bool _typing = false;

  static const _suggestions = [
    'My kitchen pipe is leaking, what should I do?',
    'My AC is not cooling properly',
    'The electricity keeps tripping frequently',
    'I need a deep cleaning for my house',
  ];

  // App ki services — AI ke jawab mein detect karne ke liye
  static const _services = [
    'Plumber', 'Electrician', 'Carpenter', 'Painter', 'Cleaner',
    'Cook', 'Gardener', 'Mechanic', 'AC Repair', 'Handyman',
    'Mason', 'Locksmith', 'Pest Control', 'Mover',
  ];

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = preset ?? _msgCtrl.text.trim();
    if (text.isEmpty || _typing) return;

    setState(() {
      _messages.add(_ChatMsg(text, true));
      _typing = true;
    });
    _msgCtrl.clear();
    _scrollDown();

    // History bhejo (context ke liye)
    final history = _messages
        .take(_messages.length - 1)
        .map((m) => {
              'role': m.isUser ? 'user' : 'assistant',
              'content': m.text,
            })
        .toList();

    final reply = await _ai.askAssistant(
      userMessage: text,
      helperCategory: '',
      conversationHistory: history,
    );

    if (!mounted) return;

    // [CATEGORY:xxx] tag parse karo
    String cleanReply = reply;
    String? detectedCategory;
    final catMatch = RegExp(r'\[CATEGORY:(\w[\w\s]*)\]').firstMatch(reply);
    if (catMatch != null) {
      detectedCategory = catMatch.group(1)?.trim();
      // Tag user ko na dikhe — hata do
      cleanReply = reply.replaceAll(catMatch.group(0)!, '').trim();
      if (detectedCategory == 'none') detectedCategory = null;
    }

    setState(() {
      _messages.add(_ChatMsg(cleanReply, false));
      _typing = false;
    });
    _scrollDown();

    // Agar category mili to nearby helpers fetch karo
    if (detectedCategory != null && detectedCategory.isNotEmpty) {
      _fetchAndShowHelpers(detectedCategory);
    }
  }

  // Nearby helpers Firestore se fetch kar ke chat mein cards dikhao
  Future<void> _fetchAndShowHelpers(String category) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('helpers')
          .where('category', isEqualTo: category)
          .where('status', isEqualTo: 'available')
          .limit(3)
          .get();

      if (snap.docs.isEmpty || !mounted) return;

      final helpers = snap.docs.map((d) {
        final data = d.data();
        return {
          'uid': d.id,
          'name': data['name'] ?? 'Helper',
          'rating': (data['rating'] ?? 0.0).toDouble(),
          'reviews': data['totalReviews'] ?? 0,
          'category': data['category'] ?? category,
        };
      }).toList();

      // Cards message add karo
      final cardText = '📍 Nearby $category helpers available:\n' +
          helpers.map((h) =>
              '⭐ ${h['name']} — ${(h['rating'] as double).toStringAsFixed(1)} '
              '(${h['reviews']} reviews)').join('\n');

      setState(() {
        _messages.add(_ChatMsg(cardText, false, helpers: helpers));
      });
      _scrollDown();
    } catch (_) {}
  }

  // AI ke jawab mein service ka naam dhoondo (Book button ke liye)
  String? _detectService(String text) {
    final lower = text.toLowerCase();
    for (final s in _services) {
      if (lower.contains(s.toLowerCase())) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.smart_toy_rounded, size: 24),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI Helper Assistant',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w900)),
                Text('Always online',
                    style: TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _WelcomeView(onTapSuggestion: (s) => _send(s))
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_typing ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) {
                        return const _TypingBubble();
                      }
                      final m = _messages[i];
                      final service =
                          m.isUser ? null : _detectService(m.text);
                      return _Bubble(
                        msg: m,
                        suggestedService: service,
                        onBook: service == null
                            ? null
                            : () => context
                                .push('/search?category=$service'),
                      );
                    },
                  ),
          ),

          // Quick suggestions (jab chat chal rahi ho, chhoti row)
          if (_messages.isNotEmpty && !_typing)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: _suggestions
                    .map((s) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(s,
                                style: const TextStyle(fontSize: 12)),
                            backgroundColor: Colors.white,
                            side: BorderSide(
                                color: kGreen.withValues(alpha: 0.3)),
                            onPressed: () => _send(s),
                          ),
                        ))
                    .toList(),
              ),
            ),

          // Input bar
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                  color: Colors.black.withValues(alpha: 0.04),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Describe your problem...',
                        filled: true,
                        fillColor: AppColors.lightBg,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _send,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      height: 48, width: 48,
                      decoration: const BoxDecoration(
                        color: kGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Welcome view (khali chat) ──────────────────────────────────────────
class _WelcomeView extends StatelessWidget {
  final ValueChanged<String> onTapSuggestion;
  const _WelcomeView({required this.onTapSuggestion});

  static const Color kGreen = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 30),
          Container(
            height: 90, width: 90,
            decoration: BoxDecoration(
              color: kGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: kGreen, size: 46),
          ),
          const SizedBox(height: 20),
          const Text('Hello! 👋',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text(
            'Describe your home problem — I will first suggest a quick solution, then recommend the right helper.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          ..._AiAssistantScreenState._suggestions.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => onTapSuggestion(s),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kGreen.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded,
                          color: kGreen, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            )),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14, color: Colors.black38),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chat bubble ─────────────────────────────────────────────────────────
class _Bubble extends StatelessWidget {
  final _ChatMsg msg;
  final String? suggestedService;
  final VoidCallback? onBook;

  static const Color kGreen = AppColors.primary;

  const _Bubble({
    required this.msg,
    this.suggestedService,
    this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = msg.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              height: 30, width: 30,
              decoration: BoxDecoration(
                color: kGreen.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.smart_toy_rounded,
                  color: kGreen, size: 17),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: isUser ? kGreen : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                        color: Colors.black.withValues(alpha: 0.05),
                      ),
                    ],
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      color: isUser ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ),

                // Book Now button jab AI ne service suggest ki
                if (suggestedService != null && onBook != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: InkWell(
                      onTap: onBook,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: kGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_rounded,
                                color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Find $suggestedService',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Nearby helper cards (AI ne suggest kiye)
                if (msg.helpers != null && msg.helpers!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      children: msg.helpers!.map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => context.push('/helper/${h['uid']}'),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: kGreen.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      kGreen.withValues(alpha: 0.12),
                                  child: Text(
                                    (h['name'] as String)[0].toUpperCase(),
                                    style: const TextStyle(
                                      color: kGreen,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(h['name'] as String,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          )),
                                      Row(
                                        children: [
                                          const Icon(Icons.star_rounded,
                                              color: Colors.amber, size: 14),
                                          const SizedBox(width: 2),
                                          Text(
                                            '${(h['rating'] as double).toStringAsFixed(1)} '
                                            '(${h['reviews']} reviews)',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: kGreen,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('Book',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                      )),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Typing indicator ────────────────────────────────────────────────────
class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 30, width: 30,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.smart_toy_rounded,
              color: AppColors.primary, size: 17),
        ),
        const SizedBox(width: 8),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Row(
              children: List.generate(3, (i) {
                final v = ((_c.value * 3 - i).clamp(0.0, 1.0) - 0.5)
                        .abs() *
                    2;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    height: 7, width: 7,
                    decoration: BoxDecoration(
                      color: Colors.black26
                          .withValues(alpha: 0.15 + 0.35 * (1 - v)),
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}
