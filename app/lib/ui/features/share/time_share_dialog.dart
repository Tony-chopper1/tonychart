import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

class TimeShareDialog extends StatefulWidget {
  const TimeShareDialog({
    super.key,
    required this.thread,
    required this.viewModel,
  });

  final ChatThread thread;
  final AppViewModel viewModel;

  static Future<void> show(
    BuildContext context, {
    required ChatThread thread,
    required AppViewModel viewModel,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TimeShareDialog(thread: thread, viewModel: viewModel),
    );
  }

  @override
  State<TimeShareDialog> createState() => _TimeShareDialogState();
}

class _TimeShareDialogState extends State<TimeShareDialog> {
  ShareMode _mode = ShareMode.readOnlySnapshot;
  Duration _ttl = const Duration(hours: 24);
  int? _maxUses = 1;
  ShareLinkRecord? _generated;

  void _generate() {
    final record = widget.viewModel.createShareLink(
      chatId: widget.thread.id,
      mode: _mode,
      ttl: _ttl,
      maxUses: _mode == ShareMode.liveInvite ? _maxUses : null,
    );
    setState(() => _generated = record);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.share_arrival_time_outlined, color: AppPalette.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Time-Based Share · ${widget.thread.title}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<ShareMode>(
                segments: const [
                  ButtonSegment(
                    value: ShareMode.readOnlySnapshot,
                    label: Text('Snapshot'),
                    icon: Icon(Icons.link_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: ShareMode.liveInvite,
                    label: Text('Invite'),
                    icon: Icon(Icons.group_add_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: ShareMode.disappearingTimer,
                    label: Text('Timer'),
                    icon: Icon(Icons.timer_outlined, size: 16),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (set) => setState(() {
                  _mode = set.first;
                  _generated = null;
                }),
              ),
              const SizedBox(height: 12),
              Text(
                switch (_mode) {
                  ShareMode.readOnlySnapshot =>
                    'Encrypts a frozen chat snapshot client-side. The decryption key stays in the URL #fragment so the server never sees it.',
                  ShareMode.liveInvite =>
                    'Creates a temporary join link for this live conversation that auto-revokes on expiry or max uses.',
                  ShareMode.disappearingTimer =>
                    'Sets a per-chat auto-delete timer for new messages sent in this conversation.',
                },
                style: TextStyle(fontSize: 13, color: colors.subtleText),
              ),
              const SizedBox(height: 14),
              const Text(
                'Duration / Expiry',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in const [
                    (Duration(minutes: 5), '5 min'),
                    (Duration(hours: 1), '1 hour'),
                    (Duration(hours: 24), '24 hours'),
                    (Duration(days: 7), '7 days'),
                  ])
                    ChoiceChip(
                      label: Text(option.$2),
                      selected: _ttl == option.$1,
                      onSelected: (_) => setState(() => _ttl = option.$1),
                    ),
                ],
              ),
              if (_mode == ShareMode.liveInvite) ...[
                const SizedBox(height: 14),
                const Text(
                  'Max Uses',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final uses in const [1, 5, 25])
                      ChoiceChip(
                        label: Text('$uses'),
                        selected: _maxUses == uses,
                        onSelected: (_) => setState(() => _maxUses = uses),
                      ),
                  ],
                ),
              ],
              if (_generated != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppPalette.encrypted.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppPalette.encrypted.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _mode == ShareMode.disappearingTimer
                            ? 'Disappearing timer updated!'
                            : 'Expiring link created (Phase 1 mock):',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppPalette.encrypted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        _generated!.url,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                      if (_mode != ShareMode.disappearingTimer) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _generated!.url),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Link copied to clipboard'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy link'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_mode == ShareMode.disappearingTimer)
          TextButton(
            onPressed: () {
              widget.viewModel.setDisappearingTimer(widget.thread.id, null);
              Navigator.pop(context);
            },
            child: const Text('Turn off timer'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: _generate,
          child: Text(
            _mode == ShareMode.disappearingTimer
                ? 'Apply Timer'
                : 'Generate Link',
          ),
        ),
      ],
    );
  }
}
