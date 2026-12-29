import 'dart:async';

import 'package:flutter/material.dart';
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
    final c = TonyColors.of(context);
    final qrPayload =
        'tonychart://link?user=${widget.viewModel.currentUsername}&nonce=$_nonce&ttl=$_secondsLeft';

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
            constraints: const BoxConstraints(maxWidth: 420),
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
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: QrImageView(
                      data: qrPayload,
                      size: 210,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Log in by QR Code',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final step in const [
                    ('1', 'Open tonychart on your phone'),
                    ('2', 'Go to Settings → Devices → Link Desktop'),
                    ('3', 'Point your camera at this screen to confirm'),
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
                                fontSize: 13.5,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Refreshes in ${_secondsLeft}s',
                        style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _secondsLeft = 60;
                          _nonce++;
                        }),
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
