import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';
import 'package:tonychart/ui/features/chats/message_bubble.dart';
import 'package:tonychart/ui/features/chats/sticker_gif_picker.dart';

class ConversationView extends StatefulWidget {
  const ConversationView({
    super.key,
    required this.thread,
    required this.viewModel,
    required this.onOpenShare,
    this.onBack,
    this.onToggleInfo,
  });

  final ChatThread thread;
  final AppViewModel viewModel;
  final VoidCallback onOpenShare;
  final VoidCallback? onBack;
  final VoidCallback? onToggleInfo;

  @override
  State<ConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<ConversationView> {
  final TextEditingController _composerController = TextEditingController();
  bool _showPicker = false;
  bool _sendSilent = false;
  bool _sendAsStego = false;
  DateTime? _scheduledFor;

  @override
  void dispose() {
    _composerController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _composerController.text.trim();
    if (text.isEmpty) return;
    widget.viewModel.sendTextMessage(
      chatId: widget.thread.id,
      text: text,
      isSilent: _sendSilent,
      scheduledFor: _scheduledFor,
      isStegoHidden: _sendAsStego,
    );
    _composerController.clear();
    setState(() {
      _scheduledFor = null;
      _sendAsStego = false;
    });
  }

  Future<void> _pickSchedule() async {
    final chosen = await showModalBottomSheet<Duration>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Schedule encrypted message',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Phase 1 tags message locally as scheduled.'),
            ),
            ListTile(
              leading: const Icon(Icons.timer_10_rounded),
              title: const Text('In 10 minutes'),
              onTap: () => Navigator.pop(context, const Duration(minutes: 10)),
            ),
            ListTile(
              leading: const Icon(Icons.schedule_rounded),
              title: const Text('In 1 hour'),
              onTap: () => Navigator.pop(context, const Duration(hours: 1)),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('Tomorrow morning (+9h)'),
              onTap: () => Navigator.pop(context, const Duration(hours: 9)),
            ),
            if (_scheduledFor != null)
              ListTile(
                leading: const Icon(Icons.clear_rounded),
                title: const Text('Clear schedule'),
                onTap: () => Navigator.pop(context, Duration.zero),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    setState(() {
      _scheduledFor = chosen == Duration.zero ? null : DateTime.now().add(chosen);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);
    final thread = widget.thread;
    final messages = widget.viewModel.messagesFor(thread.id);

    return Scaffold(
      backgroundColor: colors.chatCanvas,
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              )
            : null,
        titleSpacing: widget.onBack != null ? 0 : 16,
        title: InkWell(
          onTap: widget.onToggleInfo,
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              UserAvatar(
                name: thread.title,
                color: thread.avatarColor,
                radius: 19,
                isOnline: thread.isOnline,
                isBot: thread.isBot,
                isGroup: thread.isGroup,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            thread.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.lock_rounded,
                          size: 13,
                          color: thread.isHiddenVault
                              ? AppPalette.stealth
                              : AppPalette.encrypted,
                        ),
                      ],
                    ),
                    Text(
                      thread.isBot
                          ? 'Bot · privacy mode ON'
                          : thread.isGroup
                              ? '${thread.memberCount ?? 0} members · Sender Keys'
                              : thread.isOnline
                                  ? 'online · Double Ratchet'
                                  : 'last seen recently',
                      style: TextStyle(fontSize: 12, color: colors.subtleText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Time-based share & disappearing timer',
            onPressed: widget.onOpenShare,
            icon: const Icon(Icons.share_arrival_time_outlined),
          ),
          if (widget.onToggleInfo != null)
            IconButton(
              tooltip: 'Chat info',
              onPressed: widget.onToggleInfo,
              icon: const Icon(Icons.info_outline_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          if (thread.disappearingTimer != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: AppPalette.warning.withValues(alpha: 0.14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: AppPalette.warning,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Disappearing messages active (${thread.disappearingTimer!.inHours >= 1 ? '${thread.disappearingTimer!.inHours}h' : '${thread.disappearingTimer!.inMinutes}m'})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.warning,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                return MessageBubble(
                  message: msg,
                  showSenderName: thread.isGroup,
                  onReply: () => widget.viewModel.setReplyPreview(msg.text),
                );
              },
            ),
          ),
          if (widget.viewModel.replyPreview != null)
            Container(
              color: Theme.of(context).colorScheme.surface,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.reply_rounded, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.viewModel.replyPreview!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: colors.subtleText),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => widget.viewModel.setReplyPreview(null),
                  ),
                ],
              ),
            ),
          if (_sendSilent || _scheduledFor != null || _sendAsStego)
            Container(
              color: Theme.of(context).colorScheme.surface,
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Wrap(
                spacing: 6,
                children: [
                  if (_sendSilent)
                    const StatusPill(
                      label: 'Silent',
                      icon: Icons.notifications_off_outlined,
                      color: AppPalette.primary,
                    ),
                  if (_scheduledFor != null)
                    const StatusPill(
                      label: 'Scheduled',
                      icon: Icons.schedule_rounded,
                      color: AppPalette.warning,
                    ),
                  if (_sendAsStego)
                    const StatusPill(
                      label: 'Stego image',
                      icon: Icons.image_search_rounded,
                      color: AppPalette.stealth,
                    ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Stickers & GIFs',
                  onPressed: () => setState(() => _showPicker = !_showPicker),
                  icon: Icon(
                    _showPicker
                        ? Icons.keyboard_alt_outlined
                        : Icons.emoji_emotions_outlined,
                  ),
                ),
                IconButton(
                  tooltip: 'Hide text inside image (steganography)',
                  onPressed: () => setState(() => _sendAsStego = !_sendAsStego),
                  icon: Icon(
                    Icons.image_search_rounded,
                    color: _sendAsStego ? AppPalette.stealth : null,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _composerController,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: _sendAsStego
                          ? 'Hidden payload to embed in image…'
                          : 'Write an encrypted message…',
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Toggle silent send',
                  onPressed: () => setState(() => _sendSilent = !_sendSilent),
                  icon: Icon(
                    _sendSilent
                        ? Icons.notifications_off_rounded
                        : Icons.notifications_none_rounded,
                    color: _sendSilent ? AppPalette.primary : null,
                  ),
                ),
                IconButton(
                  tooltip: 'Schedule message',
                  onPressed: _pickSchedule,
                  icon: Icon(
                    Icons.schedule_rounded,
                    color: _scheduledFor != null ? AppPalette.warning : null,
                  ),
                ),
                const SizedBox(width: 2),
                IconButton.filled(
                  tooltip: 'Send message',
                  onPressed: _send,
                  icon: Icon(
                    _scheduledFor != null
                        ? Icons.schedule_send_rounded
                        : Icons.send_rounded,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
          if (_showPicker)
            StickerGifPicker(
              stickers: widget.viewModel.stickerPack,
              gifPresets: widget.viewModel.gifPresets,
              onStickerSelected: (emoji) {
                widget.viewModel.sendSticker(chatId: thread.id, emoji: emoji);
              },
              onGifSelected: (tag) {
                widget.viewModel.sendGif(chatId: thread.id, tag: tag);
              },
            ),
        ],
      ),
    );
  }
}
