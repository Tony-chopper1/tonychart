import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _usernameController =
      TextEditingController(text: 'tonychart_dev');
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();
  bool _showQrMode = false;
  bool _isRegister = true;
  bool _busy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    widget.viewModel.checkServerHealth();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = _usernameController.text.trim();
    final pass = _passwordController.text;
    if (user.isEmpty) return;

    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    final online = await widget.viewModel.checkServerHealth();
    if (!online || pass.isEmpty) {
      // Graceful offline/demo fallback when server isn't started yet
      widget.viewModel.signIn(user);
      if (mounted) setState(() => _busy = false);
      return;
    }

    final ok = _isRegister
        ? await widget.viewModel.registerWithServer(
            username: user,
            password: pass,
            displayName: _displayNameController.text.trim().isEmpty
                ? null
                : _displayNameController.text.trim(),
          )
        : await widget.viewModel.loginWithServer(
            username: user,
            password: pass,
          );

    if (mounted) {
      setState(() {
        _busy = false;
        if (!ok) _statusMessage = widget.viewModel.authError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final online = widget.viewModel.serverOnline;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 410),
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
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isRegister ? 'Create tonychart account' : 'Sign in to tonychart',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: (online ? AppPalette.green : AppPalette.amber)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      online
                          ? 'Rust Axum online · ${widget.viewModel.apiBaseUrl}'
                          : 'Offline demo mode (start server for live auth)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: online ? AppPalette.green : AppPalette.amber,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_showQrMode) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: QrImageView(
                        data:
                            'tonychart://pair?pk=ephemeral_${DateTime.now().minute}',
                        size: 196,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Scan from tonychart on iOS or Android.',
                      style: TextStyle(fontSize: 13, color: c.textSubtle),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () =>
                            widget.viewModel.signIn(_usernameController.text),
                        child: const Text('Continue'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _showQrMode = false),
                      child: const Text('Sign in with username instead'),
                    ),
                  ] else ...[
                    if (_isRegister) ...[
                      TextField(
                        controller: _displayNameController,
                        decoration: InputDecoration(
                          hintText: 'Display name (optional)',
                          filled: true,
                          fillColor: c.inputFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: _usernameController,
                      decoration: InputDecoration(
                        hintText: 'Username',
                        prefixText: '@',
                        filled: true,
                        fillColor: c.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: 'Password / Passkey',
                        filled: true,
                        fillColor: c.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _statusMessage!,
                        style: const TextStyle(
                          color: AppPalette.red,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _busy ? null : _submit,
                        child: Text(
                          _busy
                              ? 'Connecting…'
                              : _isRegister
                                  ? 'Create Account'
                                  : 'Sign In',
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => setState(() {
                        _isRegister = !_isRegister;
                        _statusMessage = null;
                      }),
                      child: Text(
                        _isRegister
                            ? 'Already have an account? Sign in'
                            : 'Need an account? Register',
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _showQrMode = true),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: const Text('Log in by QR Code'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
