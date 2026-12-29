import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class QrLinkScreen extends StatefulWidget {
  const QrLinkScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<QrLinkScreen> createState() => _QrLinkScreenState();
}

class _QrLinkScreenState extends State<QrLinkScreen> {
  Timer? _timer;
  int _secondsLeft = 60;
  int _nonce = 1;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft <= 1) {
          _secondsLeft = 60;
          _nonce++;
        } else {
          _secondsLeft--;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);
    final qrPayload =
        'tonychart://link?user=${widget.viewModel.currentUsername}&nonce=$_nonce&ttl=$_secondsLeft';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Link Desktop Device (QR)'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const StatusPill(
                      label: 'Windows · Linux · macOS',
                      icon: Icons.devices_rounded,
                      color: AppPalette.primary,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Scan with your phone to link this desktop',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Uses an ephemeral X25519 pairing code. Past encrypted history syncs device-to-device upon approval.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.subtleText, fontSize: 13.5),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: QrImageView(
                        data: qrPayload,
                        size: 220,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: AppPalette.warning,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Rotates in ${_secondsLeft}s',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: () => setState(() {
                            _secondsLeft = 60;
                            _nonce++;
                          }),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Rotate now'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
