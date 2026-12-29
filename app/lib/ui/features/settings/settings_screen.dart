import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel, this.onBack});

  final AppViewModel viewModel;
  final VoidCallback? onBack;

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final c = TonyColors.of(context);
    final nameController =
        TextEditingController(text: viewModel.currentDisplayName);
    final handleController = TextEditingController(
      text: viewModel.currentUsername.replaceFirst(RegExp(r'^@'), ''),
    );
    final bioController = TextEditingController(text: viewModel.currentBio);

    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Display name',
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
                  controller: handleController,
                  decoration: InputDecoration(
                    labelText: 'Username',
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
                  controller: bioController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Bio',
                    filled: true,
                    fillColor: c.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        viewModel.updateProfile(
                          displayName: nameController.text,
                          username: handleController.text,
                          bio: bioController.text,
                        );
                        Navigator.pop(context);
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    nameController.dispose();
    handleController.dispose();
    bioController.dispose();
  }

  Future<void> _showApprovePairingDialog(BuildContext context) async {
    final c = TonyColors.of(context);
    final idController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Approve Desktop QR',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Paste the Pairing ID shown on the desktop QR screen.',
                  style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: idController,
                  decoration: InputDecoration(
                    hintText: 'pairing-id-uuid',
                    filled: true,
                    fillColor: c.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, idController.text.trim()),
                      child: const Text('Approve'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    idController.dispose();
    if (result == null || result.isEmpty || !context.mounted) return;
    final msg = await viewModel.approvePairingId(result);
    if (!context.mounted || msg == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final devices = viewModel.devices;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: c.header,
        leading: onBack != null
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: c.textSubtle),
                onPressed: onBack,
              )
            : null,
        title: const Text('Settings'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: c.hairline),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Account header card with pencil edit button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    UserAvatar(
                      name: viewModel.currentDisplayName,
                      color: AppPalette.blueLight,
                      radius: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            viewModel.currentDisplayName,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            viewModel.currentUsername,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: c.accent,
                            ),
                          ),
                          if (viewModel.currentBio.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              viewModel.currentBio,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  TextStyle(fontSize: 12.5, color: c.textSubtle),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit profile',
                      onPressed: () => _showEditProfileDialog(context),
                      icon: Icon(
                        Icons.edit_rounded,
                        color: c.accent,
                        size: 20,
                      ),
                    ),
                    TextButton(
                      onPressed: viewModel.signOut,
                      child: const Text(
                        'Log out',
                        style: TextStyle(color: AppPalette.red),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Appearance & Privacy group
              const _SectionLabel('Privacy & Appearance'),
              _SettingsGroup(
                children: [
                  SwitchListTile(
                    secondary: const SettingIconBadge(
                      icon: Icons.dark_mode_rounded,
                      color: Color(0xFF5865F2),
                    ),
                    title: const Text('Dark Mode'),
                    value: viewModel.isDarkMode,
                    onChanged: (_) => viewModel.toggleTheme(),
                  ),
                  SwitchListTile(
                    secondary: const SettingIconBadge(
                      icon: Icons.screenshot_rounded,
                      color: AppPalette.green,
                    ),
                    title: const Text('Anti-screenshot protection'),
                    value: viewModel.antiScreenshotEnabled,
                    onChanged: viewModel.setAntiScreenshot,
                  ),
                  SwitchListTile(
                    secondary: const SettingIconBadge(
                      icon: Icons.blur_on_rounded,
                      color: AppPalette.teal,
                    ),
                    title: const Text('Privacy blur overlay'),
                    value: viewModel.privacyBlurEnabled,
                    onChanged: viewModel.setPrivacyBlur,
                  ),
                  ListTile(
                    leading: const SettingIconBadge(
                      icon: Icons.visibility_off_rounded,
                      color: AppPalette.violet,
                    ),
                    title: const Text('Passcode & Hidden Vault'),
                    subtitle: Text(
                      'Configure real & decoy PIN (or type /vault in search)',
                      style: TextStyle(fontSize: 12, color: c.textSubtle),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: c.textSubtle,
                    ),
                    onTap: () => viewModel.setSection(AppSection.vault),
                  ),
                  ListTile(
                    leading: const SettingIconBadge(
                      icon: Icons.warning_amber_rounded,
                      color: AppPalette.red,
                    ),
                    title: const Text('Panic lock now'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: c.textSubtle,
                    ),
                    onTap: viewModel.triggerPanicLock,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Linked Devices group
              const _SectionLabel('Devices'),
              _SettingsGroup(
                children: [
                  ListTile(
                    leading: const SettingIconBadge(
                      icon: Icons.qr_code_2_rounded,
                      color: AppPalette.blueLight,
                    ),
                    title: const Text('Link Desktop Device (QR)'),
                    subtitle: Text(
                      viewModel.hasLiveSession
                          ? 'Live Rust session connected'
                          : 'Sign in online to sync live devices',
                      style: TextStyle(fontSize: 12, color: c.textSubtle),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: c.textSubtle,
                    ),
                    onTap: () => viewModel.setSection(AppSection.qrLink),
                  ),
                  ListTile(
                    leading: const SettingIconBadge(
                      icon: Icons.verified_rounded,
                      color: AppPalette.green,
                    ),
                    title: const Text('Approve QR Pairing ID'),
                    subtitle: Text(
                      'Confirm a waiting desktop QR link',
                      style: TextStyle(fontSize: 12, color: c.textSubtle),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: c.textSubtle,
                    ),
                    onTap: () => _showApprovePairingDialog(context),
                  ),
                  for (final device in devices)
                    ListTile(
                      leading: SettingIconBadge(
                        icon: device.platform.contains('Android') ||
                                device.platform.contains('iOS')
                            ? Icons.smartphone_rounded
                            : Icons.laptop_rounded,
                        color: AppPalette.orange,
                      ),
                      title: Text(device.name),
                      subtitle: Text(
                        '${device.platform} · ${device.lastActive}',
                        style: TextStyle(fontSize: 12, color: c.textSubtle),
                      ),
                      trailing: device.isCurrent
                          ? Text(
                              'Current',
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : TextButton(
                              onPressed: () =>
                                  viewModel.unlinkDevice(device.id),
                              child: const Text('Terminate'),
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Recovery key
              const _SectionLabel('Recovery Key'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  viewModel.recoveryPhrase,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    color: c.textPrimary,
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: c.textSubtle,
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.sidebar,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 60, color: c.hairline),
            children[i],
          ],
        ],
      ),
    );
  }
}
