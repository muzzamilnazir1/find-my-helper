// ═════════════════════════════════════════════════════════════════════
//  Chat List  +  Chat Room  — both in one file
// ═════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/states.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/services.dart';

// ─── Chat List Screen ─────────────────────────────────────────────────────

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatsAsync = ref.watch(chatListProvider);
    final currentUid =
        ref.watch(authStateProvider).valueOrNull?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Messages',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: chatsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const ErrorState(message: 'Could not load. Check your internet.'),
        data: (chats) {
          if (chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline,
                      size: 60, color: AppColors.lightBorder),
                  const SizedBox(height: 16),
                  const Text('No messages yet',
                    style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('Chat with a helper after booking.',
                    style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (_, __) => const Divider(
                indent: 76, height: 1),
            itemBuilder: (ctx, i) {
              final chat = chats[i];
              final chatId = chat['id'] as String;
              final participants =
                  List<String>.from(chat['participants'] ?? []);
              final otherId = participants.firstWhere(
                  (id) => id != currentUid,
                  orElse: () => '');

              // Naam nikalo — chat doc mein helperName/userName hote hain.
              // Jo current user NAHI hai, uska naam dikhao.
              final helperId = chat['helperId'] as String? ?? '';
              final helperName = chat['helperName'] as String? ?? '';
              final userName = chat['userName'] as String? ?? '';
              // Backup: senderName_<id> field (naye chats mein save hota)
              final backupName =
                  chat['senderName_$otherId'] as String? ?? '';
              String otherName;
              if (currentUid == helperId) {
                otherName = userName.isNotEmpty
                    ? userName
                    : (backupName.isNotEmpty ? backupName : 'User');
              } else {
                otherName = helperName.isNotEmpty
                    ? helperName
                    : (backupName.isNotEmpty ? backupName : 'Helper');
              }

              final lastMsg  = chat['lastMessage'] as String? ?? '';
              final lastTime = chat['lastMessageAt'] != null
                  ? (chat['lastMessageAt'] as dynamic).toDate()
                  : DateTime.now();
              final unread = (chat['unreadCount'] ?? 0) as int;

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 6),
                leading: CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text(
                    otherName.isEmpty ? '?' : otherName[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    )),
                ),
                title: Text(otherName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(lastMsg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(timeago.format(lastTime),
                      style: const TextStyle(
                        color: AppColors.textHint, fontSize: 11)),
                    if (unread > 0) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                onTap: () {
                  ref.read(chatServiceProvider).markAsRead(chatId);
                  // Naam + doosre bande ki profile id pass karo.
                  final isMeHelper = currentUid == helperId;
                  // Agar helperId field nahi hai (purani chats), to
                  // maan lo doosra banda helper hai (user side se).
                  final profileId = isMeHelper
                      ? ''
                      : (helperId.isNotEmpty ? helperId : otherId);
                  context.push('/chat/$otherId', extra: {
                    'name': otherName,
                    'helperId': profileId,
                    'otherUserId': otherId,
                    'isOtherHelper': !isMeHelper,
                  });
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ─── Chat Room Screen ─────────────────────────────────────────────────────

class ChatRoomScreen extends ConsumerStatefulWidget {
  final String chatId;      // the other user's UID here
  final String? otherName;  // display name (optional)
  final String? helperId;   // helper profile id (only when other is helper)
  final String? otherUserId; // user profile id (when other is a customer)
  final bool isOtherHelper; // doosra banda helper hai?
  const ChatRoomScreen({
    super.key,
    required this.chatId,
    this.otherName,
    this.helperId,
    this.otherUserId,
    this.isOtherHelper = true,
  });

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _msgCtrl  = TextEditingController();
  final _scrollCtrl = ScrollController();

  String get _derivedChatId {
    final me = ref.read(authStateProvider).valueOrNull?.uid ?? '';
    final ids = [me, widget.chatId]..sort();
    return ids.join('_');
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    final me = ref.read(authStateProvider).valueOrNull?.uid ?? '';
    await ref.read(chatServiceProvider).sendMessage(
      senderId:   me,
      receiverId: widget.chatId,
      content:    text,
    );
    _scrollBottom();
  }

  // Doosre bande ki profile kholo (helper ya customer)
  void _openOtherProfile() {
    if (widget.isOtherHelper) {
      final id = (widget.helperId != null && widget.helperId!.isNotEmpty)
          ? widget.helperId!
          : widget.chatId;
      context.push('/helper/$id');
    } else {
      final id = widget.otherUserId ?? widget.chatId;
      final name = widget.otherName ?? 'Customer';
      context.push('/user-profile/$id?name=$name');
    }
  }

  Future<void> _callOther() async {
    // Helper ka phone Firestore se nikaalo (agar helperId hai)
    if (widget.helperId != null && widget.helperId!.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('helpers')
            .doc(widget.helperId)
            .get();
        final phone = doc.data()?['phone'] as String?;
        if (phone != null && phone.isNotEmpty) {
          await launchUrl(Uri.parse('tel:$phone'));
          return;
        }
      } catch (_) {}
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number not available')),
      );
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync =
        ref.watch(chatMessagesProvider(_derivedChatId));
    final myUid = ref.watch(authStateProvider).valueOrNull?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: _openOtherProfile,
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  (widget.otherName ?? widget.chatId).isNotEmpty
                      ? (widget.otherName ?? widget.chatId)[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(widget.otherName ?? 'Chat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15)),
              ),
            ],
          ),
        ),
        actions: [
          // Profile button — helper ya customer, dono ke liye
          IconButton(
            icon: const Icon(Icons.person_rounded),
            tooltip: 'View Profile',
            onPressed: _openOtherProfile,
          ),
          // Call button
          IconButton(
            icon: const Icon(Icons.call_rounded),
            tooltip: 'Call',
            onPressed: () => _callOther(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => const ErrorState(message: 'Could not load. Check your internet.'),
              data: (msgs) {
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => _scrollBottom());
                if (msgs.isEmpty) {
                  return const Center(
                    child: Text('Send a message to start the chat',
                      style: TextStyle(
                        color: AppColors.textSecondary)));
                }
                return ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final m = msgs[i];
                    final isMe = m.senderId == myUid;

                    // Date separator
                    final showDate = i == 0 ||
                        msgs[i - 1].sentAt.day != m.sentAt.day;

                    return Column(
                      children: [
                        if (showDate) _DateLabel(m.sentAt),
                        _ChatBubble(message: m, isMe: isMe),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // Input bar
          Container(
            padding: EdgeInsets.fromLTRB(
                12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(
                    color: AppColors.lightBorder.withValues(alpha: 0.5))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  onPressed: _send,
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  child: const Icon(Icons.send, color: Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  const _ChatBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMe
                    ? AppColors.primary
                    : Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(16),
                  topRight:    const Radius.circular(16),
                  bottomLeft:  Radius.circular(isMe ? 16 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 16),
                ),
                border: isMe
                    ? null
                    : Border.all(
                        color: AppColors.lightBorder.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    message.content,
                    style: TextStyle(
                      color: isMe ? Colors.white : AppColors.textPrimary,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${message.sentAt.hour.toString().padLeft(2, '0')}:'
                    '${message.sentAt.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: isMe
                          ? Colors.white54
                          : AppColors.textHint,
                      fontSize: 10,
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

class _DateLabel extends StatelessWidget {
  final DateTime date;
  const _DateLabel(this.date);

  @override
  Widget build(BuildContext context) {
    final now   = DateTime.now();
    final isToday = date.day == now.day &&
        date.month == now.month &&
        date.year == now.year;
    final label = isToday
        ? 'Today'
        : '${date.day}/${date.month}/${date.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.lightBorder.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            )),
        ),
      ),
    );
  }
}
