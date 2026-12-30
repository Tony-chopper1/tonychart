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
  bool _submitting = false;

  Future<void> _generate() async {
    setState(() => _submitting = true);
    final record = await widget.viewModel.createShareLinkLive(
      chatId: widget.thread.id,
      mode: _mode,
      ttl: _ttl,
      maxUses: _mode == ShareMode.liveInvite ? _maxUses : null,
    );
    if (!mounted) return;
    setState(() {
      _generated = record;
      _submitting = false;
    });
  }

  String _formatRemaining(DateTime expiresAt) {
    final diff = expiresAt.difference(DateTime.now());
    if (diff.isNegative) return 'expired';
    if (diff.inDays >= 1) return '${diff.inDays}d left';
    if (diff.inHours >= 1) return '${diff.inHours}h left';
    return '${diff.inMinutes.clamp(1, 59)}m left';
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Share · ${widget.thread.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: c.inputFill,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  children: [
                    for (final tab in const [
                      (ShareMode.readOnlySnapshot, 'Snapshot'),
                      (ShareMode.liveInvite, 'Invite'),
                      (ShareMode.disappearingTimer, 'Auto-Delete'),
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _mode = tab.$1;
                            _generated = null;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _mode == tab.$1
                                  ? c.sidebar
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              tab.$2,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: _mode == tab.$1
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: _mode == tab.$1
                                    ? c.textPrimary
                                    : c.textSubtle,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                switch (_mode) {
                  ShareMode.readOnlySnapshot =>
                    'Freezes this chat into a client-encrypted link. The key stays in #fragment so the server never sees it.',
                  ShareMode.liveInvite =>
                    'Generates a temporary invite link that auto-expires after the timer or max uses.',
                  ShareMode.disappearingTimer =>
                    'Automatically deletes new messages in this chat after the selected timer.',
                },
                style: TextStyle(fontSize: 13, color: c.textSubtle),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opt in const [
                    (Duration(minutes: 5), '5m'),
                    (Duration(hours: 1), '1h'),
                    (Duration(hours: 24), '24h'),
                    (Duration(days: 7), '7d'),
                  ])
                    _PillOption(
                      label: opt.$2,
                      selected: _ttl == opt.$1,
                      onTap: () => setState(() => _ttl = opt.$1),
                    ),
                ],
              ),
              if (_mode == ShareMode.liveInvite) ...[
                const SizedBox(height: 12),
                Text(
                  'Max uses',
                  style: TextStyle(fontSize: 12, color: c.textSubtle),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final uses in const [1, 5, 25])
                      _PillOption(
                        label: '$uses',
                        selected: _maxUses == uses,
                        onTap: () => setState(() => _maxUses = uses),
                      ),
                  ],
                ),
              ],
              if (_generated != null) ...[
                const SizedBox(height: 14),
                if (_mode != ShareMode.disappearingTimer &&
                    _generated!.shortCode.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: c.inputFill,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'CODE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: c.textSubtle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SelectableText(
                            _generated!.shortCode,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: c.accent,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy code',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: _generated!.shortCode),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Short code copied'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            size: 18,
                            color: c.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.inputFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          _mode == ShareMode.disappearingTimer
                              ? 'Timer applied!'
                              : _generated!.url,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      if (_mode != ShareMode.disappearingTimer)
                        IconButton(
                          tooltip: 'Copy link',
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: _generated!.url),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Link copied'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: Icon(Icons.link_rounded, size: 18, color: c.accent),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_mode == ShareMode.disappearingTimer)
                    TextButton(
                      onPressed: () {
                        widget.viewModel
                            .setDisappearingTimer(widget.thread.id, null);
                        Navigator.pop(context);
                      },
                      child: const Text('Turn off'),
                    ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submitting ? null : _generate,
                    child: Text(
                      _submitting
                          ? 'Encrypting…'
                          : (_mode == ShareMode.disappearingTimer
                              ? 'Apply Timer'
                              : 'Generate Link'),
                    ),
                  ),
                ],
              ),
              Builder(
                builder: (context) {
                  final activeLinks = widget.viewModel
                      .shareLinksFor(widget.thread.id)
                      .where((s) => s.mode != ShareMode.disappearingTimer)
                      .take(3)
                      .toList();
                  if (activeLinks.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      Divider(height: 1, color: c.hairline),
                      const SizedBox(height: 10),
                      Text(
                        'Active links',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.textSubtle,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final link in activeLinks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                link.mode == ShareMode.readOnlySnapshot
                                    ? Icons.lock_outline_rounded
                                    : Icons.link_rounded,
                                size: 14,
                                color: c.textSubtle,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${link.shortCode.isNotEmpty ? '${link.shortCode} · ' : ''}${link.mode == ShareMode.readOnlySnapshot ? 'Snapshot' : 'Invite'} · ${_formatRemaining(link.expiresAt)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: AppPalette.red,
                                ),
                                onPressed: () async {
                                  await widget.viewModel
                                      .revokeShareLink(link.id);
                                  if (!mounted) return;
                                  setState(() {
                                    if (_generated?.id == link.id) {
                                      _generated = null;
                                    }
                                  });
                                },
                                child: const Text(
                                  'Revoke',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillOption extends StatelessWidget {
  const _PillOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.inputFill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : c.textPrimary,
          ),
        ),
      ),
    );
  }
}
