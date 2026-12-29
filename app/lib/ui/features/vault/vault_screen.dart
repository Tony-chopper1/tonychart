import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, required this.viewModel, this.onBack});

  final AppViewModel viewModel;
  final VoidCallback? onBack;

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
          _error = 'Incorrect passcode';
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
    final c = TonyColors.of(context);
    final vaultState = widget.viewModel.vaultState;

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
        title: const Text('Passcode'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: c.hairline),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                vaultState == VaultState.locked
                    ? Icons.lock_rounded
                    : Icons.lock_open_rounded,
                size: 38,
                color: c.accent,
              ),
              const SizedBox(height: 14),
              Text(
                vaultState == VaultState.locked
                    ? 'Enter your passcode'
                    : vaultState == VaultState.realUnlocked
                        ? 'Vault unlocked'
                        : 'Decoy inbox active',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Demo: 1234 = real vault · 0000 = decoy',
                style: TextStyle(fontSize: 12, color: c.textSubtle),
              ),
              const SizedBox(height: 22),
              if (vaultState != VaultState.locked)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: widget.viewModel.lockVault,
                  child: const Text('Lock'),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    4,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 13,
                      height: 13,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length ? c.accent : Colors.transparent,
                        border: Border.all(
                          color: _error != null ? AppPalette.red : c.textSubtle,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 18,
                  child: _error != null
                      ? Text(
                          _error!,
                          style: const TextStyle(
                            color: AppPalette.red,
                            fontSize: 12.5,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final digit in row)
                          _PadButton(
                            label: digit,
                            onTap: () => _pressDigit(digit),
                          ),
                      ],
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const SizedBox(width: 66),
                    _PadButton(label: '0', onTap: () => _pressDigit('0')),
                    SizedBox(
                      width: 66,
                      height: 66,
                      child: IconButton(
                        onPressed: _backspace,
                        icon: Icon(
                          Icons.backspace_outlined,
                          color: c.textSubtle,
                        ),
                      ),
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

class _PadButton extends StatelessWidget {
  const _PadButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Material(
      color: c.sidebar,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 66,
          height: 66,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: c.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
