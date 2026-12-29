import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';

class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.showSenderName,
    required this.onReply,
  });

  final ChatMessage message;
  final bool showSenderName;
  final VoidCallback onReply;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _stegoRevealed = false;

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final colors = ChatBubbleColors.of(context);
    final isOutgoing = msg.isOutgoing;
    final timeStr = DateFormat('HH:mm').format(msg.timestamp);
    final bubbleColor = isOutgoing ? colors.outgoing : colors.incoming;
    final metaColor = isOutgoing ? colors.outgoingMeta : colors.subtleText;

    return Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: GestureDetector(
          onLongPress: widget.onReply,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 14),
            padding: msg.kind == MessageKind.sticker
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                : const EdgeInsets.fromLTRB(12, 8, 12, 6),
            decoration: msg.kind == MessageKind.sticker
                ? null
                : BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(14),
                      topRight: const Radius.circular(14),
                      bottomLeft: Radius.circular(isOutgoing ? 14 : 4),
                      bottomRight: Radius.circular(isOutgoing ? 4 : 14),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showSenderName && !isOutgoing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      msg.senderName,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                if (msg.replyToPreview != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border(
                        left: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      msg.replyToPreview!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: metaColor),
                    ),
                  ),
                switch (msg.kind) {
                  MessageKind.sticker => Text(
                      msg.stickerEmoji ?? msg.text,
                      style: const TextStyle(fontSize: 58, height: 1.1),
                    ),
                  MessageKind.gif => Container(
                      width: 210,
                      height: 112,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            AppPalette.stealth,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Text(
                              (msg.gifTag ?? 'GIF').toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'GIF · E2EE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  MessageKind.stegoImage => InkWell(
                      onTap: () =>
                          setState(() => _stegoRevealed = !_stegoRevealed),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 240,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppPalette.stealth.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppPalette.stealth.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.image_search_rounded,
                                  size: 16,
                                  color: AppPalette.stealth,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Steganography Image',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.stealth,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _stegoRevealed
                                  ? 'Decoded hidden note: "${msg.text}"'
                                  : 'Tap to reveal encrypted payload hidden inside pixels.',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  MessageKind.text => Text(
                      msg.text,
                      style: const TextStyle(fontSize: 14.5, height: 1.32),
                    ),
                },
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (msg.isSilent) ...[
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 12,
                        color: metaColor,
                      ),
                      const SizedBox(width: 4),
                    ],
                    if (msg.scheduledFor != null) ...[
                      Icon(Icons.schedule_rounded, size: 12, color: metaColor),
                      const SizedBox(width: 4),
                    ],
                    if (msg.disappearsAfter != null) ...[
                      const Icon(
                        Icons.timer_outlined,
                        size: 12,
                        color: AppPalette.warning,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      timeStr,
                      style: TextStyle(fontSize: 11, color: metaColor),
                    ),
                    if (isOutgoing) ...[
                      const SizedBox(width: 4),
                      Icon(
                        msg.status == MessageStatus.scheduled
                            ? Icons.schedule_send_rounded
                            : Icons.done_all_rounded,
                        size: 14,
                        color: metaColor,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
