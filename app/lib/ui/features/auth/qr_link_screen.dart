import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

class QrLinkScreen extends StatefulWidget {
  const QrLinkScreen({super.key, required this.viewModel, this.onBack});

  final AppViewModel viewModel;
  final VoidCallback? onBack;

  @override
  State<QrLinkScreen> createState() => _QrLinkScreenState();
}

class _QrLinkScreenState extends State<QrLinkScreen> {
  Timer? _countdownTimer;
  Timer? _pollTimer;
  int _secondsLeft = 60;
  int _nonce = 1;
  String? _pairingId;
  String? _qrPayload;
  String _statusLabel = 'Checking Rust server…';
  bool _isLive = false;

  @override
  void initState() {
    super.initState();
    _createSession();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft <= 1) {
          _secondsLeft = 60;
          _nonce++;
          unawaited(_createSession());
        } else {
          _secondsLeft--;
        }
      });
    });
  }

  Future<void> _createSession() async {
    _pollTimer?.cancel();
    final online = await widget.viewModel.checkServerHealth();
    if (!mounted) return;

    if (!online) {
      setState(() {
        _isLive = false;
        _pairingId = null;
        _qrPayload =
            'tonychart://link?user=${widget.viewModel.currentUsername}&nonce=$_nonce';
        _statusLabel = 'Offline preview (start Rust server for live pairing)';
      });
      return;
    }

    try {
      final res = await widget.viewModel.api.createPairing(
        deviceName: 'TonyChart Desktop',
        platform: 'Linux Desktop',
      );
      if (!mounted) return;
      final id = res['pairing_id'] as String;
      setState(() {
        _isLive = true;
        _pairingId = id;
        _qrPayload = res['qr_payload'] as String;
        _secondsLeft = (res['ttl_seconds'] as num?)?.toInt() ?? 60;
        _statusLabel = 'Waiting for approval…';
      });
      _startPolling(id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLive = false;
        _statusLabel = 'Could not reach pairing endpoint';
      });
    }
  }

  void _startPolling(String pairingId) {
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final res = await widget.viewModel.api.pollPairing(pairingId);
        if (!mounted) return;
        final status = res['status'] as String?;
        if (status == 'approved') {
          _pollTimer?.cancel();
          setState(() => _statusLabel = 'Approved! Linking session…');
          widget.viewModel.completeQrPairing(res);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Desktop device paired via Rust server!'),
            ),
          );
        } else if (status == 'expired') {
          _pollTimer?.cancel();
          unawaited(_createSession());
        }
      } catch (_) {
        // Ignore transient poll errors.
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final payload = _qrPayload ??
        'tonychart://link?user=${widget.viewModel.currentUsername}&nonce=$_nonce';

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
        title: const Text('Link Desktop Device'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: c.hairline),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: c.sidebar,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (_isLive ? AppPalette.green : AppPalette.amber)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _statusLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _isLive ? AppPalette.green : AppPalette.amber,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: QrImageView(data: payload, size: 206),
                  ),
                  if (_pairingId != null) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: _pairingId!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pairing ID copied'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: c.inputFill,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'ID: $_pairingId',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.copy_rounded, size: 14, color: c.accent),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Log in by QR Code',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final step in const [
                    ('1', 'Open tonychart on your signed-in device'),
                    ('2', 'Go to Settings → Devices → Approve QR Pairing'),
                    ('3', 'Scan this QR or paste the Pairing ID above'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: c.accent.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              step.$1,
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              step.$2,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Refreshes in ${_secondsLeft}s',
                        style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _secondsLeft = 60;
                            _nonce++;
                          });
                          unawaited(_createSession());
                        },
                        child: const Text('Refresh now'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
