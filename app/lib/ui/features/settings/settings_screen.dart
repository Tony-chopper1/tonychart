import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final devices = viewModel.devices;
    final colors = ChatBubbleColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Privacy')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppPalette.primary,
                    child: Icon(Icons.person_rounded, color: Colors.white),
                  ),
                  title: Text(
                    viewModel.currentUsername,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('E2EE identity active · Phase 1 mock'),
                  trailing: TextButton(
                    onPressed: viewModel.signOut,
                    child: const Text('Sign out'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Dark theme'),
                      value: viewModel.isDarkMode,
                      onChanged: (_) => viewModel.toggleTheme(),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.screenshot_outlined),
                      title: const Text('Anti-screenshot protection'),
                      subtitle: const Text(
                        'Blocks screen capture hooks (native enforcement in Phase 5).',
                      ),
                      value: viewModel.antiScreenshotEnabled,
                      onChanged: viewModel.setAntiScreenshot,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.blur_on_rounded),
                      title: const Text('Privacy blur overlay'),
                      subtitle: const Text('Obscures chats when app loses focus.'),
                      value: viewModel.privacyBlurEnabled,
                      onChanged: viewModel.setPrivacyBlur,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        color: AppPalette.danger,
                      ),
                      title: const Text('Panic lock now'),
                      subtitle: const Text(
                        'Locks hidden vault and hides all chats instantly.',
                      ),
                      trailing: OutlinedButton(
                        onPressed: viewModel.triggerPanicLock,
                        child: const Text('Lock'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.devices_rounded, size: 19),
                          const SizedBox(width: 8),
                          const Text(
                            'Linked Devices',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () =>
                                viewModel.setSection(AppSection.qrLink),
                            icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                            label: const Text('Link Desktop QR'),
                          ),
                        ],
                      ),
                      for (final device in devices)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            device.platform.contains('Android') ||
                                    device.platform.contains('iOS')
                                ? Icons.smartphone_rounded
                                : Icons.laptop_rounded,
                          ),
                          title: Text(device.name),
                          subtitle:
                              Text('${device.platform} · ${device.lastActive}'),
                          trailing: device.isCurrent
                              ? Text(
                                  'This device',
                                  style: TextStyle(
                                    color: colors.subtleText,
                                    fontSize: 12,
                                  ),
                                )
                              : TextButton(
                                  onPressed: () =>
                                      viewModel.unlinkDevice(device.id),
                                  child: const Text('Unlink'),
                                ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Zero-Knowledge Recovery Phrase (mock)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        viewModel.recoveryPhrase,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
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
