import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';
import 'package:tonychart/ui/features/auth/google_account_picker_dialog.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isSignUp = true;
  bool _showQrMode = false;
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmailAuth() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_isSignUp && username.isEmpty) {
      setState(() => _statusMessage = 'Please enter a username.');
      return;
    }
    if (!_isSignUp && email.isEmpty && username.isEmpty) {
      setState(() => _statusMessage = 'Please enter your email or username.');
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    // Prefer Firebase Auth when initialized (Android / iOS / macOS / Windows)
    if (widget.viewModel.isFirebaseReady &&
        email.isNotEmpty &&
        password.length >= 6) {
      final ok = _isSignUp
          ? await widget.viewModel.signUpWithFirebaseEmail(
              username: username,
              email: email,
              password: password,
            )
          : await widget.viewModel.loginWithFirebaseEmail(
              email: email,
              password: password,
            );
      if (mounted) {
        setState(() {
          _busy = false;
          if (!ok) _statusMessage = widget.viewModel.authError;
        });
      }
      return;
    }

    final online = await widget.viewModel.checkServerHealth();
    if (!online || password.isEmpty) {
      widget.viewModel.signIn(
        username.isNotEmpty ? username : email.split('@').first,
        email: email.isNotEmpty ? email : null,
      );
      if (mounted) setState(() => _busy = false);
      return;
    }

    final ok = _isSignUp
        ? await widget.viewModel.registerWithServer(
            username: username,
            email: email.isEmpty ? null : email,
            password: password,
          )
        : await widget.viewModel.loginWithServer(
            username: email.isNotEmpty ? email : username,
            password: password,
          );

    if (mounted) {
      setState(() {
        _busy = false;
        if (!ok) _statusMessage = widget.viewModel.authError;
      });
    }
  }

  Future<void> _continueWithGoogle() async {
    final username = _usernameController.text.trim();
    if (_isSignUp && username.isEmpty) {
      setState(
        () => _statusMessage = 'Enter a username first to continue with Google.',
      );
      return;
    }

    // Use native OS Google Sign-In via Firebase when supported & initialized
    if (widget.viewModel.isFirebaseReady) {
      setState(() {
        _busy = true;
        _statusMessage = null;
      });
      final ok = await widget.viewModel.signInWithFirebaseGoogle(
        usernameOverride: username.isNotEmpty ? username : null,
      );
      if (mounted) {
        setState(() {
          _busy = false;
          if (!ok && widget.viewModel.authError != null) {
            _statusMessage = widget.viewModel.authError;
          }
        });
      }
      return;
    }

    final chosen = await GoogleAccountPickerDialog.show(context);
    if (chosen == null || !mounted) return;

    final resolvedUsername = username.isNotEmpty
        ? username
        : chosen.email.split('@').first;
    widget.viewModel.signIn(
      resolvedUsername,
      email: chosen.email,
      displayName: chosen.displayName,
      provider: 'google',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final online = widget.viewModel.serverOnline;
    final firebaseReady = widget.viewModel.isFirebaseReady;
    final recents = widget.viewModel.recentAccounts;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: c.sidebar,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/logo.png',
                    width: 82,
                    height: 82,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'tonychart',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: (firebaseReady || online
                              ? AppPalette.green
                              : AppPalette.amber)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      firebaseReady
                          ? 'Firebase Auth ready'
                          : online
                              ? 'Rust Axum online'
                              : 'Offline mode · ready to sign in',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: firebaseReady || online
                            ? AppPalette.green
                            : AppPalette.amber,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // First choice: Sign Up vs Log In
                  if (!_showQrMode) ...[
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: c.inputFill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ModeButton(
                              label: 'Sign Up',
                              selected: _isSignUp,
                              onTap: () => setState(() {
                                _isSignUp = true;
                                _statusMessage = null;
                              }),
                            ),
                          ),
                          Expanded(
                            child: _ModeButton(
                              label: 'Log In',
                              selected: !_isSignUp,
                              onTap: () => setState(() {
                                _isSignUp = false;
                                _statusMessage = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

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
                    const SizedBox(height: 12),
                    Text(
                      'Scan from tonychart on iOS or Android.',
                      style: TextStyle(fontSize: 13, color: c.textSubtle),
                    ),
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: () => setState(() => _showQrMode = false),
                      child: const Text('Back to Sign Up / Log In'),
                    ),
                  ] else if (_isSignUp) ...[
                    // Sign Up: Username box (always shown for both Google & Email)
                    TextField(
                      controller: _usernameController,
                      decoration: _inputDecoration(
                        c,
                        hint: 'Enter username',
                        prefixText: '@',
                        icon: Icons.alternate_email_rounded,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Google Sign-Up button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _continueWithGoogle,
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
                        label: const Text('Sign up with Google'),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(child: Divider(color: c.hairline)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'or with email',
                              style:
                                  TextStyle(fontSize: 12, color: c.textSubtle),
                            ),
                          ),
                          Expanded(child: Divider(color: c.hairline)),
                        ],
                      ),
                    ),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration(
                        c,
                        hint: 'Enter email',
                        icon: Icons.email_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      onSubmitted: (_) => _submitEmailAuth(),
                      decoration: _inputDecoration(
                        c,
                        hint: 'Enter password',
                        icon: Icons.lock_outline_rounded,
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
                        onPressed: _busy ? null : _submitEmailAuth,
                        child: Text(_busy ? 'Creating…' : 'Sign Up'),
                      ),
                    ),
                  ] else ...[
                    // Log In: Show recently logged-in accounts first
                    if (recents.isNotEmpty) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Recently logged in',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textSubtle,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final account in recents)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                widget.viewModel.signInWithRecent(account),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: c.inputFill,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  UserAvatar(
                                    name: account.displayName,
                                    color: account.avatarColor,
                                    radius: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          account.displayName,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13.5,
                                            color: c.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${account.username}${account.email.isNotEmpty ? ' · ${account.email}' : ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: c.textSubtle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    account.provider == 'google'
                                        ? Icons.g_mobiledata_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 19,
                                    color: c.accent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(child: Divider(color: c.hairline)),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'or another account',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSubtle,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: c.hairline)),
                          ],
                        ),
                      ),
                    ],
                    TextField(
                      controller: _emailController,
                      decoration: _inputDecoration(
                        c,
                        hint: 'Email or username',
                        icon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      onSubmitted: (_) => _submitEmailAuth(),
                      decoration: _inputDecoration(
                        c,
                        hint: 'Enter password',
                        icon: Icons.lock_outline_rounded,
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
                        onPressed: _busy ? null : _submitEmailAuth,
                        child: Text(_busy ? 'Signing in…' : 'Log In'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _continueWithGoogle,
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
                        label: const Text('Log in with Google'),
                      ),
                    ),
                    const SizedBox(height: 4),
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

  InputDecoration _inputDecoration(
    TonyColors c, {
    required String hint,
    required IconData icon,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      prefixIcon: Icon(icon, size: 19, color: c.textSubtle),
      filled: true,
      fillColor: c.inputFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected
              ? (c.isDark ? Colors.white.withValues(alpha: 0.16) : Colors.white)
              : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? c.textPrimary : c.textSubtle,
          ),
        ),
      ),
    );
  }
}
