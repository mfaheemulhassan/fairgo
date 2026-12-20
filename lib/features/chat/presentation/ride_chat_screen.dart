import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../rides/domain/message_model.dart';
import '../../rides/presentation/ride_controller.dart';

class RideChatScreen extends ConsumerStatefulWidget {
  const RideChatScreen({required this.rideId, super.key});

  final String rideId;

  @override
  ConsumerState<RideChatScreen> createState() => _RideChatScreenState();
}

class _RideChatScreenState extends ConsumerState<RideChatScreen> {
  static const _uuid = Uuid();
  final _ctrl = TextEditingController();
  final List<MessageModel> _localMessages = [];

  static const _quickReplies = [
    "I'm at the pickup pin",
    'On my way!',
    'Wait 2 minutes please',
    'Wearing a green jacket',
  ];

  @override
  void initState() {
    super.initState();
    _localMessages.add(
      MessageModel(
        id: 'welcome-1',
        rideId: widget.rideId,
        senderId: 'other',
        text: 'Assalam-o-Alaikum! I am on my way to pick you up.',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _ctrl.clear();

    final auth = ref.read(authControllerProvider);
    final msg = MessageModel(
      id: _uuid.v4(),
      rideId: widget.rideId,
      senderId: auth.user?.uid ?? 'me',
      text: trimmed,
      createdAt: DateTime.now(),
    );

    setState(() => _localMessages.add(msg));

    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).sendMessage(msg);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final myId = auth.user?.uid ?? 'me';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ride Chat')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _localMessages.length,
              itemBuilder: (context, i) {
                final m = _localMessages[i];
                final isMe = m.senderId == myId || m.senderId == 'me';
                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    constraints: const BoxConstraints(maxWidth: 270),
                    decoration: BoxDecoration(
                      color: isMe
                          ? AppColors.primary
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      m.text,
                      style: TextStyle(
                        color: isMe ? Colors.white : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: _quickReplies.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => ActionChip(
                label: Text(_quickReplies[i]),
                onPressed: () => _send(_quickReplies[i]),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: _send,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _send(_ctrl.text),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded),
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
