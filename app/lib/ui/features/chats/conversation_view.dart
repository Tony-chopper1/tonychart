import 'dart:typed_data';
import 'dart:ui';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/glass_surface.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';
import 'package:tonychart/ui/features/chats/forward_message_dialog.dart';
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

  Future<void> _pickAndShareImage() async {
    const typeGroup = XTypeGroup(
      label: 'Images',
      extensions: <String>['jpg', 'jpeg', 'png', 'webp', 'gif'],
      mimeTypes: <String>['image/*'],
    );
    final XFile? file;
    try {
      file = await openFile(acceptedTypeGroups: const [typeGroup]);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open image picker: $e')),
      );
      return;
    }
    if (file == null || !mounted) return;

    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read selected image: $e')),
      );
      return;
    }
    if (!mounted) return;
    if (bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected image is empty.')),
      );
      return;
    }
    if (bytes.length > 8 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Image is too large (${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB). Max size is 8 MB.',
          ),
        ),
      );
      return;
    }

    final fileName = file.name.trim().isNotEmpty ? file.name.trim() : 'photo.jpg';
    final caption = await showDialog<String>(
      context: context,
      builder: (_) => _ConfirmAttachmentDialog(
        title: 'Share Image',
        fileName: fileName,
        bytes: bytes,
        isImage: true,
      ),
    );
    if (caption == null || !mounted) return;

    final err = await widget.viewModel.sendImageMessage(
      chatId: widget.thread.id,
      fileName: fileName,
      bytes: bytes,
      caption: caption,
    );
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
    _scrollToBottom();
  }

  Future<void> _pickAndShareFile() async {
    final XFile? file;
    try {
      // No type filter so Android lets the user pick ANY file (PDF, ZIP, MP4, MP3, etc.)
      file = await openFile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open file picker: $e')),
      );
      return;
    }
    if (file == null || !mounted) return;

    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read selected file: $e')),
      );
      return;
    }
    if (!mounted) return;
    if (bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected file is empty.')),
      );
      return;
    }
    if (bytes.length > 8 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'File is too large (${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB). Max size is 8 MB.',
          ),
        ),
      );
      return;
    }

    final fileName = file.name.trim().isNotEmpty ? file.name.trim() : 'file';
    final caption = await showDialog<String>(
      context: context,
      builder: (_) => _ConfirmAttachmentDialog(
        title: 'Share File',
        fileName: fileName,
        bytes: bytes,
        isImage: false,
      ),
    );
    if (caption == null || !mounted) return;

    final err = await widget.viewModel.sendFileMessage(
      chatId: widget.thread.id,
      fileName: fileName,
      bytes: bytes,
      caption: caption,
    );
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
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
                'Schedule encrypted message',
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

    return Column(
      children: [
        // Frosted top header bar inside the floating chat card
        Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.hairline)),
          ),
          child: Row(
            children: [
              if (widget.onBack != null)
                IconButton(
                  icon: Icon(Icons.arrow_back_rounded, color: c.textSubtle),
                  onPressed: widget.onBack,
                ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: widget.onToggleInfo,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => AvatarZoomDialog.show(
                            context,
                            name: thread.title,
                            color: thread.avatarColor,
                            isGroup: thread.isGroup,
                          ),
                          child: UserAvatar(
                            name: thread.title,
                            color: thread.avatarColor,
                            radius: 20,
                            isOnline: thread.isOnline,
                            isGroup: thread.isGroup,
                            onlineBorderColor: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                thread.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                thread.isGroup
                                    ? '${thread.memberCount ?? 0} members · E2EE'
                                    : '${thread.isOnline ? 'online' : 'last seen recently'} · ${thread.handle}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSubtle,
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
              // Bubbly liquid-glass sage-mint Share droplet pill (borderless)
              LiquidBubbleButton(
                tooltip: 'Time-based share',
                onTap: widget.onOpenShare,
                radius: 18,
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                tintStart: c.sageBg.withValues(alpha: 0.85),
                tintEnd: c.sageBg.withValues(alpha: 0.62),
                blurSigma: 14,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 15, color: c.sageText),
                    const SizedBox(width: 5),
                    Text(
                      'Share',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.sageText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (widget.onToggleInfo != null)
                IconButton(
                  tooltip: 'Chat info',
                  onPressed: widget.onToggleInfo,
                  icon: Icon(
                    Icons.view_sidebar_outlined,
                    color: c.textSubtle,
                    size: 20,
                  ),
                ),
            ],
          ),
        ),

        // Soft pastel mesh canvas + bubbles + floating composer pill
        Expanded(
          child: ChatMeshCanvas(
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
                        onReact: (emoji) => widget.viewModel.toggleReaction(
                          chatId: thread.id,
                          messageId: msg.id,
                          emoji: emoji,
                        ),
                        onForward: () => ForwardMessageDialog.show(
                          context,
                          message: msg,
                          viewModel: widget.viewModel,
                        ),
                      );

                      if (!showDate) return bubble;

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: c.datePill,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        c.panelShadow.withValues(alpha: 0.10),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                _dateLabel(msg.timestamp),
                                style: TextStyle(
                                  color: c.datePillText,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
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
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: c.incomingBubble,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.cardBorder),
                      ),
                      child: Row(
                        children: [
                          if (widget.viewModel.replyPreview != null) ...[
                            Icon(
                              Icons.reply_rounded,
                              size: 16,
                              color: c.accent,
                            ),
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
                          ] else
                            Wrap(
                              spacing: 8,
                              children: [
                                if (_sendSilent)
                                  _ModeChip(
                                    label: 'Silent',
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
                                    label: 'Stego image',
                                    icon: Icons.image_search_rounded,
                                    onClear: () =>
                                        setState(() => _sendAsStego = false),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),

                // Sleek floating liquid-glass composer pill inside chat card
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: c.panelShadow.withValues(alpha: 0.16),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: c.isDark
                                  ? [
                                      c.incomingBubble.withValues(alpha: 0.52),
                                      c.incomingBubble.withValues(alpha: 0.34),
                                    ]
                                  : [
                                      const Color(0xFFEDF4F8).withValues(alpha: 0.48),
                                      const Color(0xFFDFECF2).withValues(alpha: 0.30),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: c.panelBorder,
                              width: 1.3,
                            ),
                          ),
                          child: Row(
                      children: [
                        PopupMenuButton<String>(
                          tooltip: 'Attach & hidden options',
                          icon: Icon(
                            Icons.attach_file_rounded,
                            color: c.textSubtle,
                            size: 20,
                          ),
                          onSelected: (value) {
                            if (value == 'image') {
                              _pickAndShareImage();
                            } else if (value == 'file') {
                              _pickAndShareFile();
                            } else if (value == 'silent') {
                              setState(() => _sendSilent = !_sendSilent);
                            } else if (value == 'schedule') {
                              _pickSchedule();
                            } else if (value == 'stego') {
                              setState(() => _sendAsStego = !_sendAsStego);
                            } else if (value == 'share') {
                              widget.onOpenShare();
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'image',
                              child: Row(
                                children: [
                                  Icon(Icons.image_outlined, size: 18),
                                  SizedBox(width: 10),
                                  Text('Share image'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'file',
                              child: Row(
                                children: [
                                  Icon(Icons.insert_drive_file_outlined, size: 18),
                                  SizedBox(width: 10),
                                  Text('Share file'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'silent',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.notifications_off_outlined,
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
                                  Icon(Icons.schedule_rounded, size: 18),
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
                                    Icons.share_arrival_time_outlined,
                                    size: 18,
                                  ),
                                  SizedBox(width: 10),
                                  Text('Time-based share'),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: TextField(
                            controller: _composerController,
                            onSubmitted: (_) => _send(),
                            style: TextStyle(
                              fontSize: 14,
                              color: c.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: _sendAsStego
                                  ? 'Hidden note to embed in image…'
                                  : 'Write a message to ${thread.title}…',
                              hintStyle: TextStyle(
                                color: c.textSubtle,
                                fontSize: 13.5,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Stickers & GIFs',
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              setState(() => _showPicker = !_showPicker),
                          icon: Icon(
                            _showPicker
                                ? Icons.keyboard_alt_outlined
                                : Icons.sentiment_satisfied_rounded,
                            color: c.textSubtle,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 4),
                        LiquidBubbleButton(
                          tooltip: 'Send message',
                          onTap: _send,
                          width: 42,
                          height: 42,
                          radius: 21,
                          blurSigma: 20,
                          tintStart: c.selectedStart.withValues(alpha: 0.62),
                          tintEnd: c.selectedEnd.withValues(alpha: 0.84),
                          child: Icon(
                            _scheduledFor != null
                                ? Icons.schedule_send_rounded
                                : Icons.arrow_upward_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

                if (_showPicker)
                  StickerGifPicker(
                    stickers: widget.viewModel.stickerPack,
                    gifPresets: widget.viewModel.gifPresets,
                    onSearchGifs: widget.viewModel.searchGifs,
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.accentSoft,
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

class _ConfirmAttachmentDialog extends StatefulWidget {
  const _ConfirmAttachmentDialog({
    required this.title,
    required this.fileName,
    required this.bytes,
    required this.isImage,
  });

  final String title;
  final String fileName;
  final Uint8List bytes;
  final bool isImage;

  @override
  State<_ConfirmAttachmentDialog> createState() =>
      _ConfirmAttachmentDialogState();
}

class _ConfirmAttachmentDialogState extends State<_ConfirmAttachmentDialog> {
  final TextEditingController _captionCtrl = TextEditingController();

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  String _formatSize(int length) {
    final kb = length / 1024.0;
    if (kb >= 1024) return '${(kb / 1024).toStringAsFixed(1)} MB';
    return '${kb.toStringAsFixed(0)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${widget.fileName} · ${_formatSize(widget.bytes.length)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.textSubtle),
              ),
              const SizedBox(height: 12),
              if (widget.isImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 220,
                      minWidth: double.infinity,
                    ),
                    child: Image.memory(
                      widget.bytes,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 120,
                        color: c.inputFill,
                        alignment: Alignment.center,
                        child: Text(
                          'Preview unavailable (will still send)',
                          style: TextStyle(fontSize: 12, color: c.textSubtle),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.inputFill,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.insert_drive_file_rounded,
                        size: 32,
                        color: c.accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.fileName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              '${_formatSize(widget.bytes.length)} · E2EE encrypted',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _captionCtrl,
                style: TextStyle(fontSize: 13.5, color: c.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Add a caption (optional)…',
                  hintStyle: TextStyle(color: c.textSubtle, fontSize: 13),
                  filled: true,
                  fillColor: c.inputFill,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        Navigator.pop(context, _captionCtrl.text.trim()),
                    icon: const Icon(Icons.upload_rounded, size: 17),
                    label: Text(widget.isImage ? 'Send Photo' : 'Send File'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
