import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Soft liquid-glass message bubble with steel-slate outgoing gradient,
/// interactive reaction pills, and rich file attachment preview.
class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.showSenderName,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.onReply,
    required this.onReact,
    required this.onForward,
  });

  final ChatMessage message;
  final bool showSenderName;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback onReply;
  final ValueChanged<String> onReact;
  final VoidCallback onForward;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _stegoRevealed = false;
  bool _hovered = false;

  Future<void> _showMessageActions(BuildContext context) {
    final msg = widget.message;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply_rounded),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(sheetContext);
                widget.onReply();
              },
            ),
            ListTile(
              leading: const Icon(Icons.shortcut_rounded),
              title: const Text('Forward'),
              onTap: () {
                Navigator.pop(sheetContext);
                widget.onForward();
              },
            ),
            if (msg.kind == MessageKind.text)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  Clipboard.setData(ClipboardData(text: msg.text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Copied'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final c = TonyColors.of(context);
    final isOut = msg.isOutgoing;
    final timeStr = DateFormat('HH:mm').format(msg.timestamp);
    final metaColor = isOut ? c.metaOutgoing : c.textSubtle;

    final topPad = widget.isFirstInGroup ? 8.0 : 2.0;
    final bottomPad = widget.isLastInGroup ? 8.0 : 2.0;

    final radius = BorderRadius.only(
      topLeft: Radius.circular(!isOut && !widget.isFirstInGroup ? 10 : 24),
      topRight: Radius.circular(isOut && !widget.isFirstInGroup ? 10 : 24),
      bottomLeft: Radius.circular(!isOut && widget.isLastInGroup ? 7 : 24),
      bottomRight: Radius.circular(isOut && widget.isLastInGroup ? 7 : 24),
    );

    final metaWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (msg.isSilent) ...[
          Icon(Icons.notifications_off_outlined, size: 12, color: metaColor),
          const SizedBox(width: 3),
        ],
        if (msg.scheduledFor != null) ...[
          Icon(Icons.schedule_rounded, size: 12, color: metaColor),
          const SizedBox(width: 3),
        ],
        if (msg.disappearsAfter != null) ...[
          Icon(Icons.timer_outlined, size: 12, color: metaColor),
          const SizedBox(width: 3),
        ],
        Text(
          timeStr,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: metaColor,
          ),
        ),
        if (isOut) ...[
          const SizedBox(width: 3),
          Icon(
            msg.status == MessageStatus.scheduled
                ? Icons.schedule_send_rounded
                : Icons.done_all_rounded,
            size: 14,
            color: metaColor,
          ),
        ],
      ],
    );

    Widget bubbleBody;
    if (msg.kind == MessageKind.sticker) {
      bubbleBody = Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14, right: 6),
            child: Text(
              msg.stickerEmoji ?? msg.text,
              style: const TextStyle(fontSize: 78, height: 1.0),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: c.datePill,
                borderRadius: BorderRadius.circular(10),
              ),
              child: DefaultTextStyle(
                style: TextStyle(color: c.datePillText, fontSize: 11),
                child: IconTheme(
                  data: IconThemeData(color: c.datePillText, size: 13),
                  child: metaWidget,
                ),
              ),
            ),
          ),
        ],
      );
    } else if (msg.kind == MessageKind.gif) {
      bubbleBody = ClipRRect(
        borderRadius: radius,
        child: Container(
          width: 248,
          height: 136,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.selectedStart, AppPalette.violet],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  (msg.gifTag ?? 'GIF').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    fontSize: 17,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'GIF',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DefaultTextStyle(
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                    child: IconTheme(
                      data: const IconThemeData(color: Colors.white, size: 13),
                      child: metaWidget,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      bubbleBody = Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: isOut
                  ? c.outgoingEnd.withValues(alpha: 0.28)
                  : c.panelShadow.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                gradient: isOut
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          c.outgoingStart.withValues(alpha: 0.80),
                          c.outgoingEnd.withValues(alpha: 0.88),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: c.isDark
                            ? [
                                c.incomingBubble.withValues(alpha: 0.54),
                                c.incomingBubble.withValues(alpha: 0.36),
                              ]
                            : [
                                const Color(0xFFEDF4F8).withValues(alpha: 0.48),
                                const Color(0xFFDFECF2).withValues(alpha: 0.30),
                              ],
                      ),
                borderRadius: radius,
                border: Border.all(
                  color: isOut
                      ? Colors.white.withValues(alpha: 0.34)
                      : c.panelBorder,
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(15, 11, 14, 9),
              child: IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            if (msg.forwardedFrom != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shortcut_rounded,
                      size: 12.5,
                      color: isOut ? c.metaOutgoing : c.accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Forwarded from ${msg.forwardedFrom}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w500,
                        color: isOut ? c.metaOutgoing : c.accent,
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.showSenderName && !isOut && widget.isFirstInGroup)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  msg.senderName,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.accent,
                  ),
                ),
              ),
            if (msg.replyToPreview != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: (isOut ? Colors.white : c.accent)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 3,
                        color: isOut ? Colors.white70 : c.accent,
                      ),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Text(
                            msg.replyToPreview!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isOut ? Colors.white : c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (msg.kind == MessageKind.image && msg.imageBytes != null) ...[
              GestureDetector(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog(
                    backgroundColor: Colors.black87,
                    insetPadding: const EdgeInsets.all(20),
                    child: Stack(
                      children: [
                        InteractiveViewer(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Image.memory(
                              msg.imageBytes!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          top: 8,
                          child: IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 280,
                      maxHeight: 260,
                    ),
                    child: Image.memory(
                      msg.imageBytes!,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              if (msg.text.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  msg.text,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isOut ? Colors.white : c.textPrimary,
                  ),
                ),
              ],
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    msg.mediaBlobId != null ? 'Uploaded · ' : '',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isOut ? Colors.white70 : c.textSubtle,
                    ),
                  ),
                  metaWidget,
                ],
              ),
            ] else if (msg.kind == MessageKind.image) ...[
              Container(
                width: 220,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.inputFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.photo_outlined,
                      size: 26,
                      color: isOut ? Colors.white : c.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg.attachmentName ?? 'Encrypted photo',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isOut ? Colors.white : c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            msg.mediaBlobId != null
                                ? 'Downloading encrypted photo…'
                                : (msg.attachmentMeta ?? 'Local photo'),
                            style: TextStyle(
                              fontSize: 11,
                              color: isOut ? Colors.white70 : c.textSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (msg.text.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  msg.text,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isOut ? Colors.white : c.textPrimary,
                  ),
                ),
              ],
              const SizedBox(height: 3),
              metaWidget,
            ] else if (msg.kind == MessageKind.file) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.inputFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppPalette.blueLight,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.palette_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg.attachmentName ?? 'attachment.bin',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            msg.attachmentMeta ?? 'Encrypted file',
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
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      msg.text,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isOut ? Colors.white : c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Align(alignment: Alignment.centerRight, child: metaWidget),
            ] else if (msg.kind == MessageKind.stegoImage)
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _stegoRevealed = !_stegoRevealed),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 240,
                      height: 108,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3E5574), Color(0xFF6B8FB8)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _stegoRevealed
                                ? Icons.visibility_rounded
                                : Icons.image_search_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _stegoRevealed
                                ? 'Hidden message revealed'
                                : 'Tap to decode hidden payload',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _stegoRevealed
                          ? msg.text
                          : 'sunset.png · encrypted payload inside',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isOut ? Colors.white : c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Align(alignment: Alignment.centerRight, child: metaWidget),
                  ],
                ),
              )
            else ...[
              Text(
                msg.text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.38,
                  color: isOut ? Colors.white : c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: metaWidget,
              ),
            ],
          ],
        ),
              ),
            ),
          ),
        ),
      );
    }

    final actions = AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: _hovered ? 1 : 0,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniActionIcon(
            icon: Icons.bolt_rounded,
            tooltip: 'React ⚡',
            onTap: () => widget.onReact('⚡'),
          ),
          _MiniActionIcon(
            icon: Icons.reply_rounded,
            tooltip: 'Reply',
            onTap: widget.onReply,
          ),
          _MiniActionIcon(
            icon: Icons.shortcut_rounded,
            tooltip: 'Forward',
            onTap: widget.onForward,
          ),
          if (msg.kind == MessageKind.text)
            _MiniActionIcon(
              icon: Icons.copy_rounded,
              tooltip: 'Copy',
              onTap: () {
                Clipboard.setData(ClipboardData(text: msg.text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Copied'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );

    final bubbleWithReactions = msg.reactions.isEmpty
        ? bubbleBody
        : Stack(
            clipBehavior: Clip.none,
            children: [
              bubbleBody,
              Positioned(
                bottom: -11,
                left: isOut ? null : 14,
                right: isOut ? 14 : null,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in msg.reactions.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _ReactionPill(
                          emoji: entry.key,
                          count: entry.value,
                          isWarm: entry.key == '❤️' || entry.key == '🔥',
                          onTap: () => widget.onReact(entry.key),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          topPad,
          22,
          msg.reactions.isNotEmpty ? bottomPad + 14 : bottomPad,
        ),
        child: Row(
          mainAxisAlignment:
              isOut ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (isOut) ...[actions, const SizedBox(width: 6)],
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: GestureDetector(
                  onLongPress: () => _showMessageActions(context),
                  child: bubbleWithReactions,
                ),
              ),
            ),
            if (!isOut) ...[const SizedBox(width: 6), actions],
          ],
        ),
      ),
    );
  }
}

class _ReactionPill extends StatelessWidget {
  const _ReactionPill({
    required this.emoji,
    required this.count,
    required this.isWarm,
    required this.onTap,
  });

  final String emoji;
  final int count;
  final bool isWarm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isWarm ? const Color(0xFFF3B389) : const Color(0xFFD5EEDA);
    final fg = isWarm ? const Color(0xFF7B341E) : const Color(0xFF1F5D3A);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$emoji $count',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

class _MiniActionIcon extends StatelessWidget {
  const _MiniActionIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 16, color: c.textSubtle),
        ),
      ),
    );
  }
}
