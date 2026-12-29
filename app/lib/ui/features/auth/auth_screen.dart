import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _usernameController =
      TextEditingController(text: 'tonychart_dev');
  bool _showQrMode = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shield_rounded,
                      size: 46,
                      color: AppPalette.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'tonychart',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                    const SizedBox(height: 6),
                    const StatusPill(
                      label: 'No phone number · End-to-End Encrypted',
                      icon: Icons.lock_rounded,
                      color: AppPalette.encrypted,
                    ),
                    const SizedBox(height: 18),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Username & Key'),
                          icon: Icon(Icons.key_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('Desktop QR'),
                          icon: Icon(Icons.qr_code_2_rounded, size: 16),
                        ),
                      ],
                      selected: {_showQrMode},
                      onSelectionChanged: (s) =>
                          setState(() => _showQrMode = s.first),
                    ),
                    const SizedBox(height: 20),
                    if (_showQrMode) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: QrImageView(
                          data:
                              'tonychart://pair?pk=demo_x25519_ephemeral_${DateTime.now().minute}',
                          size: 190,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Open tonychart on iOS or Android → Settings → Link Desktop Device to scan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: colors.subtleText),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () =>
                            widget.viewModel.signIn(_usernameController.text),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text('Simulate QR Approval (Phase 1)'),
                      ),
                    ] else ...[
                      TextField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixText: '@',
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const TextField(
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Password / Passkey',
                          prefixIcon: Icon(Icons.password_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  '12-Word Recovery Key (mock)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Regenerate',
                                  onPressed: () {
                                    widget.viewModel.regenerateRecoveryPhrase();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.refresh_rounded, size: 16),
                                ),
                              ],
                            ),
                            SelectableText(
                              widget.viewModel.recoveryPhrase,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () =>
                              widget.viewModel.signIn(_usernameController.text),
                          child: const Text('Continue to tonychart'),
                        ),
                      ),
                    ],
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
