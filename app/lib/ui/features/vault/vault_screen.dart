import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  String _pin = '';
  String? _error;

  void _pressDigit(String d) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == 4) {
      final result = widget.viewModel.unlockVaultWithPin(_pin);
      if (result == VaultState.locked) {
        setState(() {
          _error = 'Invalid PIN. Phase 1 demo: 1234 (Real Vault) or 0000 (Decoy).';
          _pin = '';
        });
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);
    final vaultState = widget.viewModel.vaultState;

    return Scaffold(
      appBar: AppBar(title: const Text('Hidden Vault & Decoy PIN')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      vaultState == VaultState.locked
                          ? Icons.visibility_off_rounded
                          : Icons.lock_open_rounded,
                      size: 42,
                      color: AppPalette.stealth,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      vaultState == VaultState.realUnlocked
                          ? 'Real Hidden Vault Unlocked'
                          : vaultState == VaultState.decoyUnlocked
                              ? 'Decoy Inbox Active'
                              : 'Enter 4-Digit Vault PIN',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Demo PINs: 1234 opens hidden chats · 0000 opens harmless decoy inbox.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: colors.subtleText),
                    ),
                    const SizedBox(height: 18),
                    if (vaultState != VaultState.locked)
                      FilledButton.icon(
                        onPressed: widget.viewModel.lockVault,
                        icon: const Icon(Icons.lock_rounded),
                        label: const Text('Lock Vault & Return'),
                      )
                    else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          4,
                          (i) => Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _pin.length
                                  ? AppPalette.stealth
                                  : colors.surfaceAlt,
                              border: Border.all(color: AppPalette.stealth),
                            ),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppPalette.danger,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      for (final row in const [
                        ['1', '2', '3'],
                        ['4', '5', '6'],
                        ['7', '8', '9'],
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (final digit in row)
                                SizedBox(
                                  width: 68,
                                  height: 52,
                                  child: OutlinedButton(
                                    onPressed: () => _pressDigit(digit),
                                    child: Text(
                                      digit,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const SizedBox(width: 68),
                          SizedBox(
                            width: 68,
                            height: 52,
                            child: OutlinedButton(
                              onPressed: () => _pressDigit('0'),
                              child: const Text(
                                '0',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 68,
                            height: 52,
                            child: IconButton(
                              onPressed: _backspace,
                              icon: const Icon(Icons.backspace_outlined),
                            ),
                          ),
                        ],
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
