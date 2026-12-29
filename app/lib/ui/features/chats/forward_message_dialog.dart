import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

/// Clean dialog allowing users to forward a message to one or multiple chats.
class ForwardMessageDialog extends StatefulWidget {
  const ForwardMessageDialog({
    super.key,
    required this.message,
    required this.viewModel,
  });

  final ChatMessage message;
  final AppViewModel viewModel;

  static Future<void> show(
    BuildContext context, {
    required ChatMessage message,
    required AppViewModel viewModel,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          ForwardMessageDialog(message: message, viewModel: viewModel),
    );
  }

  @override
  State<ForwardMessageDialog> createState() => _ForwardMessageDialogState();
}

class _ForwardMessageDialogState extends State<ForwardMessageDialog> {
  final Set<String> _selectedIds = {};
  String _query = '';

  String _previewText(ChatMessage msg) => switch (msg.kind) {
        MessageKind.image =>
          msg.text.isNotEmpty ? 'Photo · ${msg.text}' : 'Photo',
        MessageKind.sticker => '${msg.stickerEmoji ?? '🔐'} Sticker',
        MessageKind.gif => 'GIF · ${msg.gifTag ?? 'animation'}',
        MessageKind.file => msg.attachmentName ?? msg.text,
        MessageKind.stegoImage => 'Steganography image',
        MessageKind.text => msg.text,
      };

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final allThreads = widget.viewModel.visibleThreads;
    final filtered = _query.trim().isEmpty
        ? allThreads
        : allThreads
            .where(
              (t) =>
                  t.title.toLowerCase().contains(_query.toLowerCase()) ||
                  t.handle.toLowerCase().contains(_query.toLowerCase()),
            )
            .toList();

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.shortcut_rounded, color: c.accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Forward message',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: c.textSubtle, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: c.inputFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _previewText(widget.message),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(fontSize: 13.5, color: c.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search recipients…',
                  hintStyle: TextStyle(color: c.textSubtle, fontSize: 13),
                  prefixIcon:
                      Icon(Icons.search_rounded, size: 18, color: c.textSubtle),
                  filled: true,
                  fillColor: c.inputFill,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No matching chats',
                          style: TextStyle(color: c.textSubtle, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final thread = filtered[index];
                          final selected = _selectedIds.contains(thread.id);
                          return CheckboxListTile(
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            value: selected,
                            onChanged: (_) => setState(() {
                              if (selected) {
                                _selectedIds.remove(thread.id);
                              } else {
                                _selectedIds.add(thread.id);
                              }
                            }),
                            secondary: UserAvatar(
                              name: thread.title,
                              color: thread.avatarColor,
                              radius: 18,
                              isGroup: thread.isGroup,
                            ),
                            title: Text(
                              thread.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              thread.handle,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.textSubtle,
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () {
                            final count = _selectedIds.length;
                            widget.viewModel.forwardMessage(
                              message: widget.message,
                              targetChatIds: _selectedIds.toList(),
                            );
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  count == 1
                                      ? 'Message forwarded'
                                      : 'Forwarded to $count chats',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                    icon: const Icon(Icons.shortcut_rounded, size: 17),
                    label: Text(
                      _selectedIds.isEmpty
                          ? 'Forward'
                          : 'Forward (${_selectedIds.length})',
                    ),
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
