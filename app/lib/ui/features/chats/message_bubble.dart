import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';

/// Telegram-style grouped message bubble with inline timestamp, tail, and hover actions.
class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.showSenderName,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.onReply,
  });

  final ChatMessage message;
  final bool showSenderName;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback onReply;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _stegoRevealed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final c = TonyColors.of(context);
    final isOut = msg.isOutgoing;
    final timeStr = DateFormat('HH:mm').format(msg.timestamp);
    final metaColor = isOut ? c.metaOutgoing : c.textSubtle;

    final topPad = widget.isFirstInGroup ? 5.0 : 1.5;
    final bottomPad = widget.isLastInGroup ? 5.0 : 1.5;

    final radius = BorderRadius.only(
      topLeft: Radius.circular(!isOut && !widget.isFirstInGroup ? 6 : 16),
      topRight: Radius.circular(isOut && !widget.isFirstInGroup ? 6 : 16),
      bottomLeft: Radius.circular(!isOut && widget.isLastInGroup ? 4 : 16),
      bottomRight: Radius.circular(isOut && widget.isLastInGroup ? 4 : 16),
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
          style: TextStyle(fontSize: 11, color: metaColor),
        ),
        if (isOut) ...[
          const SizedBox(width: 3),
          Icon(
            msg.status == MessageStatus.scheduled
                ? Icons.schedule_send_rounded
                : Icons.done_all_rounded,
            size: 14.5,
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
              style: const TextStyle(fontSize: 82, height: 1.0),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: c.datePill,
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
      );
    } else if (msg.kind == MessageKind.gif) {
      bubbleBody = ClipRRect(
        borderRadius: radius,
        child: Container(
          width: 240,
          height: 136,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.accent, AppPalette.violet],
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
                    color: Colors.black45,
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
                    color: Colors.black45,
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
          color: isOut ? c.outgoingBubble : c.incomingBubble,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(12, 7, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showSenderName && !isOut && widget.isFirstInGroup)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  msg.senderName,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.accent,
                  ),
                ),
              ),
            if (msg.replyToPreview != null)
              Container(
                margin: const EdgeInsets.only(bottom: 5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: c.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border(left: BorderSide(color: c.accent, width: 2.5)),
                ),
                child: Text(
                  msg.replyToPreview!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.textPrimary),
                ),
              ),
            if (msg.kind == MessageKind.stegoImage)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _stegoRevealed = !_stegoRevealed),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 240,
                      height: 112,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF283E51), Color(0xFF4B79A1)],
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
                            color: Colors.white70,
                            size: 28,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _stegoRevealed
                                ? 'Hidden message revealed'
                                : 'Tap image to decode hidden note',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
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
                        fontStyle: _stegoRevealed
                            ? FontStyle.normal
                            : FontStyle.italic,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Align(alignment: Alignment.centerRight, child: metaWidget),
                  ],
                ),
              )
            else
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 10,
                runSpacing: 2,
                children: [
                  Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.32,
                      color: c.textPrimary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 1),
                    child: metaWidget,
                  ),
                ],
              ),
          ],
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
            icon: Icons.reply_rounded,
            tooltip: 'Reply',
            onTap: widget.onReply,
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

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topPad, 16, bottomPad),
        child: Row(
          mainAxisAlignment:
              isOut ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (isOut) ...[actions, const SizedBox(width: 6)],
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: GestureDetector(
                  onLongPress: widget.onReply,
                  child: bubbleBody,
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
