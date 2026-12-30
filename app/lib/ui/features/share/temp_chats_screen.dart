import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/features/share/time_share_dialog.dart';

/// Dedicated hub for time-based Temporary Chats:
/// - Paste a short share code (`TMP-XXXX-XXXX`) or full share link to open/join
/// - Browse, copy code, copy link, open, or revoke active shared temp chats
class TempChatsScreen extends StatefulWidget {
  const TempChatsScreen({
    super.key,
    required this.viewModel,
    this.onBack,
    this.onOpenedThread,
  });

  final AppViewModel viewModel;
  final VoidCallback? onBack;
  final ValueChanged<ChatThread>? onOpenedThread;

  @override
  State<TempChatsScreen> createState() => _TempChatsScreenState();
}

class _TempChatsScreenState extends State<TempChatsScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      setState(() => _error = 'Clipboard is empty.');
      return;
    }
    setState(() {
      _codeController.text = text;
      _error = null;
    });
  }

  Future<void> _joinTempChat() async {
    final raw = _codeController.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = 'Paste a short code or share link first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.viewModel.joinTempChatByCodeOrLink(raw);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.error;
    });
    if (res.thread != null) {
      _codeController.clear();
      widget.onOpenedThread?.call(res.thread!);
    }
  }

  void _copy(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _formatRemaining(DateTime expiresAt) {
    final diff = expiresAt.difference(DateTime.now());
    if (diff.isNegative) return 'expired';
    if (diff.inDays >= 1) return '${diff.inDays}d left';
    if (diff.inHours >= 1) return '${diff.inHours}h left';
    return '${diff.inMinutes.clamp(1, 59)}m left';
  }

  void _openSharePicker() {
    final vm = widget.viewModel;
    final thread = vm.selectedThread ?? vm.visibleThreads.firstOrNull;
    if (thread == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a chat first to generate a temp share code.'),
        ),
      );
      return;
    }
    TimeShareDialog.show(context, thread: thread, viewModel: vm);
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final activeShares = widget.viewModel.allActiveShareLinks;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: c.header,
        leading: widget.onBack != null
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: c.textSubtle),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('Temp Chats'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: _openSharePicker,
              icon: const Icon(Icons.ios_share_rounded, size: 17),
              label: const Text('Share'),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: c.hairline),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              // Paste Code or Link Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.sidebar,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            color: c.accent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Join Temp Chat',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                'Paste a short code (TMP-XXXX-XXXX) or full share link.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: c.textSubtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _codeController,
                      onSubmitted: (_) => _joinTempChat(),
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13.5,
                        color: c.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Paste code (TMP-XXXX-XXXX) or link…',
                        hintStyle: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 13,
                          color: c.textSubtle,
                        ),
                        prefixIcon: Icon(
                          Icons.vpn_key_outlined,
                          size: 19,
                          color: c.textSubtle,
                        ),
                        suffixIcon: TextButton(
                          onPressed: _pasteFromClipboard,
                          child: const Text('Paste'),
                        ),
                        filled: true,
                        fillColor: c.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppPalette.red,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _busy ? null : _joinTempChat,
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: Text(
                          _busy ? 'Opening…' : 'Open Temp Chat',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                child: Text(
                  'ACTIVE TEMP SHARES',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: c.textSubtle,
                  ),
                ),
              ),

              if (activeShares.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: c.sidebar,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.hourglass_empty_rounded,
                        size: 32,
                        color: c.textSubtle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No active temp shares yet',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap Share inside any chat to create a temporary code and link.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                      ),
                    ],
                  ),
                )
              else
                for (final share in activeShares)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.sidebar,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                share.mode == ShareMode.readOnlySnapshot
                                    ? Icons.lock_outline_rounded
                                    : Icons.link_rounded,
                                size: 17,
                                color: c.accent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  share.chatTitle.isNotEmpty
                                      ? share.chatTitle
                                      : 'Temp Chat',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: c.inputFill,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${share.mode == ShareMode.readOnlySnapshot ? 'Snapshot' : 'Invite'} · ${_formatRemaining(share.expiresAt)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: c.textSubtle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (share.shortCode.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: c.inputFill,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    'CODE  ',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.textSubtle,
                                    ),
                                  ),
                                  Expanded(
                                    child: SelectableText(
                                      share.shortCode,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                        color: c.accent,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Copy code',
                                    onPressed: () =>
                                        _copy(share.shortCode, 'Short code'),
                                    icon: Icon(
                                      Icons.copy_rounded,
                                      size: 16,
                                      color: c.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            share.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              color: c.textSubtle,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => _copy(share.url, 'Link'),
                                icon: const Icon(Icons.link_rounded, size: 15),
                                label: const Text('Copy Link'),
                              ),
                              FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () async {
                                  final res = await widget.viewModel
                                      .joinTempChatByCodeOrLink(
                                    share.shortCode.isNotEmpty
                                        ? share.shortCode
                                        : share.id,
                                  );
                                  if (res.thread != null && mounted) {
                                    widget.onOpenedThread?.call(res.thread!);
                                  }
                                },
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 15,
                                ),
                                label: const Text('Open'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: AppPalette.red,
                                ),
                                onPressed: () async {
                                  await widget.viewModel
                                      .revokeShareLink(share.id);
                                  if (mounted) setState(() {});
                                },
                                child: const Text('Revoke'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
