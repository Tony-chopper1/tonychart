import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

@immutable
class GoogleAccountChoice {
  const GoogleAccountChoice({
    required this.displayName,
    required this.email,
    required this.avatarColor,
  });

  final String displayName;
  final String email;
  final Color avatarColor;
}

/// Interactive Google account chooser dialog so tapping "Sign up / Log in with Google"
/// always lets the user pick an account (or enter another) instead of auto-signing in.
/// Swap [show] internals with real OAuth / Firebase Auth credentials when configured.
class GoogleAccountPickerDialog extends StatefulWidget {
  const GoogleAccountPickerDialog({super.key, this.initialAccounts = const []});

  final List<GoogleAccountChoice> initialAccounts;

  static Future<GoogleAccountChoice?> show(
    BuildContext context, {
    List<GoogleAccountChoice>? accounts,
  }) {
    final defaults = accounts ??
        const [
          GoogleAccountChoice(
            displayName: 'Tony Chopper',
            email: 'chopper282007@gmail.com',
            avatarColor: Color(0xFF3E7CB1),
          ),
          GoogleAccountChoice(
            displayName: 'Maya Lin',
            email: 'maya.lin@gmail.com',
            avatarColor: Color(0xFF26A69A),
          ),
        ];

    return showDialog<GoogleAccountChoice>(
      context: context,
      builder: (_) => GoogleAccountPickerDialog(initialAccounts: defaults),
    );
  }

  @override
  State<GoogleAccountPickerDialog> createState() =>
      _GoogleAccountPickerDialogState();
}

class _GoogleAccountPickerDialogState extends State<GoogleAccountPickerDialog> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  bool _useOther = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submitOther() {
    final email = _emailController.text.trim().toLowerCase();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter a valid Google email address.');
      return;
    }
    final name = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : email.split('@').first;
    Navigator.pop(
      context,
      GoogleAccountChoice(
        displayName: name,
        email: email,
        avatarColor: const Color(0xFF475F80),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: c.inputFill,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.g_mobiledata_rounded,
                      size: 24,
                      color: c.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Choose a Google account',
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
              const SizedBox(height: 4),
              Text(
                'to continue to tonychart',
                style: TextStyle(fontSize: 13, color: c.textSubtle),
              ),
              const SizedBox(height: 14),
              if (!_useOther) ...[
                for (final account in widget.initialAccounts) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context, account),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: account.displayName,
                            color: account.avatarColor,
                            radius: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  account.displayName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: c.textPrimary,
                                  ),
                                ),
                                Text(
                                  account.email,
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
                    ),
                  ),
                  Divider(height: 1, color: c.hairline),
                ],
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _useOther = true),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.inputFill,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 19,
                            color: c.textSubtle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Use another account',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Preview picker — real OAuth/Firebase Google sign-in can be linked once project credentials are added.',
                  style: TextStyle(fontSize: 11, color: c.textSubtle),
                ),
              ] else ...[
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Full name (optional)',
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
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  onSubmitted: (_) => _submitOther(),
                  decoration: InputDecoration(
                    hintText: 'you@gmail.com',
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
                      color: AppPalette.red,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => setState(() {
                        _useOther = false;
                        _error = null;
                      }),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _submitOther,
                      child: const Text('Continue'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
