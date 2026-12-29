import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/chat_wallpaper.dart';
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
  final ScrollController _scrollController = ScrollController();
  bool _showPicker = false;
  bool _sendSilent = false;
  bool _sendAsStego = false;
  DateTime? _scheduledFor;

  @override
  void dispose() {
    _composerController.dispose();
    _scrollController.dispose();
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickSchedule() async {
    final chosen = await showModalBottomSheet<Duration>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Schedule message',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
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
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    setState(() => _scheduledFor = DateTime.now().add(chosen));
  }

  String _dateLabel(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'Today';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day) {
      return 'Yesterday';
    }
    return DateFormat('MMMM d').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final thread = widget.thread;
    final messages = widget.viewModel.messagesFor(thread.id);

    return Scaffold(
      backgroundColor: c.canvas,
      body: Column(
        children: [
          // Slim 56px Telegram-style header
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: c.header,
              border: Border(bottom: BorderSide(color: c.hairline)),
            ),
            child: Row(
              children: [
                if (widget.onBack != null)
                  IconButton(
                    icon: Icon(Icons.arrow_back_rounded, color: c.textSubtle),
                    onPressed: widget.onBack,
                  )
                else
                  const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: widget.onToggleInfo,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: thread.title,
                            color: thread.avatarColor,
                            radius: 19,
                            isOnline: thread.isOnline,
                            isBot: thread.isBot,
                            isGroup: thread.isGroup,
                            onlineBorderColor: c.header,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        thread.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (thread.disappearingTimer != null) ...[
                                      const SizedBox(width: 5),
                                      Icon(
                                        Icons.timer_outlined,
                                        size: 13.5,
                                        color: c.accent,
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  thread.isBot
                                      ? 'bot · privacy mode'
                                      : thread.isGroup
                                          ? '${thread.memberCount ?? 0} members'
                                          : thread.isOnline
                                              ? 'online'
                                              : 'last seen recently',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: thread.isOnline
                                        ? c.accent
                                        : c.textSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Time-based share',
                  onPressed: widget.onOpenShare,
                  icon: Icon(
                    Icons.share_arrival_time_outlined,
                    color: c.textSubtle,
                    size: 21,
                  ),
                ),
                if (widget.onToggleInfo != null)
                  IconButton(
                    tooltip: 'Chat info',
                    onPressed: widget.onToggleInfo,
                    icon: Icon(
                      Icons.view_sidebar_outlined,
                      color: c.textSubtle,
                      size: 21,
                    ),
                  ),
              ],
            ),
          ),

          // Patterned Telegram wallpaper + grouped bubbles + floating composer
          Expanded(
            child: ChatWallpaper(
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final prev = index > 0 ? messages[index - 1] : null;
                        final next = index < messages.length - 1
                            ? messages[index + 1]
                            : null;

                        final showDate = prev == null ||
                            prev.timestamp.day != msg.timestamp.day ||
                            prev.timestamp.month != msg.timestamp.month;
                        final isFirst = prev == null ||
                            showDate ||
                            prev.senderName != msg.senderName ||
                            prev.isOutgoing != msg.isOutgoing;
                        final isLast = next == null ||
                            next.timestamp.day != msg.timestamp.day ||
                            next.senderName != msg.senderName ||
                            next.isOutgoing != msg.isOutgoing;

                        final bubble = MessageBubble(
                          message: msg,
                          showSenderName: thread.isGroup,
                          isFirstInGroup: isFirst,
                          isLastInGroup: isLast,
                          onReply: () =>
                              widget.viewModel.setReplyPreview(msg.text),
                        );

                        if (!showDate) return bubble;

                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: c.datePill,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _dateLabel(msg.timestamp),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            bubble,
                          ],
                        );
                      },
                    ),
                  ),

                  // Reply or active mode indicator strip
                  if (widget.viewModel.replyPreview != null ||
                      _sendSilent ||
                      _scheduledFor != null ||
                      _sendAsStego)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: c.sidebar.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            if (widget.viewModel.replyPreview != null) ...[
                              Icon(Icons.reply_rounded,
                                  size: 17, color: c.accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.viewModel.replyPreview!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () =>
                                    widget.viewModel.setReplyPreview(null),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 17,
                                  color: c.textSubtle,
                                ),
                              ),
                            ] else ...[
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (_sendSilent)
                                    _ModeChip(
                                      label: 'Silent send',
                                      icon: Icons.notifications_off_outlined,
                                      onClear: () =>
                                          setState(() => _sendSilent = false),
                                    ),
                                  if (_scheduledFor != null)
                                    _ModeChip(
                                      label:
                                          'Scheduled ${DateFormat('HH:mm').format(_scheduledFor!)}',
                                      icon: Icons.schedule_rounded,
                                      onClear: () =>
                                          setState(() => _scheduledFor = null),
                                    ),
                                  if (_sendAsStego)
                                    _ModeChip(
                                      label: 'Hide in image',
                                      icon: Icons.image_search_rounded,
                                      onClear: () =>
                                          setState(() => _sendAsStego = false),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                  // Sleek floating Telegram-style composer pill
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: c.sidebar,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.10),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'Stickers & GIFs',
                                      onPressed: () => setState(
                                        () => _showPicker = !_showPicker,
                                      ),
                                      icon: Icon(
                                        _showPicker
                                            ? Icons.keyboard_alt_outlined
                                            : Icons.sentiment_satisfied_rounded,
                                        color: c.textSubtle,
                                      ),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: _composerController,
                                        onSubmitted: (_) => _send(),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          color: c.textPrimary,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: _sendAsStego
                                              ? 'Secret note to hide in image…'
                                              : 'Message',
                                          hintStyle: TextStyle(
                                            color: c.textSubtle,
                                            fontSize: 14.5,
                                          ),
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: 'Send options',
                                      icon: Icon(
                                        Icons.add_circle_outline_rounded,
                                        color: c.textSubtle,
                                      ),
                                      onSelected: (value) {
                                        if (value == 'silent') {
                                          setState(
                                            () => _sendSilent = !_sendSilent,
                                          );
                                        } else if (value == 'schedule') {
                                          _pickSchedule();
                                        } else if (value == 'stego') {
                                          setState(
                                            () => _sendAsStego = !_sendAsStego,
                                          );
                                        } else if (value == 'share') {
                                          widget.onOpenShare();
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'silent',
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons
                                                    .notifications_off_outlined,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                _sendSilent
                                                    ? 'Disable silent send'
                                                    : 'Send silently',
                                              ),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'schedule',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.schedule_rounded,
                                                size: 18,
                                              ),
                                              SizedBox(width: 10),
                                              Text('Schedule message'),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'stego',
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.image_search_rounded,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                _sendAsStego
                                                    ? 'Normal message'
                                                    : 'Hide inside image',
                                              ),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'share',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons
                                                    .share_arrival_time_outlined,
                                                size: 18,
                                              ),
                                              SizedBox(width: 10),
                                              Text('Time-based share'),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 46,
                              height: 46,
                              child: FloatingActionButton(
                                heroTag: null,
                                elevation: 2,
                                backgroundColor: c.accent,
                                foregroundColor: Colors.white,
                                tooltip: 'Send message',
                                onPressed: _send,
                                shape: const CircleBorder(),
                                child: Icon(
                                  _scheduledFor != null
                                      ? Icons.schedule_send_rounded
                                      : Icons.send_rounded,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (_showPicker)
                    StickerGifPicker(
                      stickers: widget.viewModel.stickerPack,
                      gifPresets: widget.viewModel.gifPresets,
                      onStickerSelected: (emoji) => widget.viewModel
                          .sendSticker(chatId: thread.id, emoji: emoji),
                      onGifSelected: (tag) =>
                          widget.viewModel.sendGif(chatId: thread.id, tag: tag),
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

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.icon,
    required this.onClear,
  });

  final String label;
  final IconData icon;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: c.accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c.accent,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onClear,
            child: Icon(Icons.close_rounded, size: 13, color: c.accent),
          ),
        ],
      ),
    );
  }
}
