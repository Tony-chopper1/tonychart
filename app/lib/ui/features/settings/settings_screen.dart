import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel, this.onBack});

  final AppViewModel viewModel;
  final VoidCallback? onBack;

  Future<void> _pickProfilePhoto(BuildContext context) async {
    const typeGroup = XTypeGroup(
      label: 'Images',
      extensions: <String>['jpg', 'jpeg', 'png', 'webp', 'gif'],
    );
    try {
      final file = await openFile(acceptedTypeGroups: const [typeGroup]);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      viewModel.setProfileImage(bytes);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to pick image on this device')),
        );
      }
    }
  }

  Future<void> _showEditProfileDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => _EditProfileDialog(
        viewModel: viewModel,
        onPickPhoto: _pickProfilePhoto,
      ),
    );
  }

  Future<void> _showApprovePairingDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => const _ApprovePairingDialog(),
    );
    if (result == null || result.isEmpty || !context.mounted) return;
    final msg = await viewModel.approvePairingId(result);
    if (!context.mounted || msg == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showServerUrlDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _ServerUrlDialog(initialUrl: viewModel.apiBaseUrl),
    );
    if (result == null || result.isEmpty || !context.mounted) return;
    final online = await viewModel.setServerUrl(result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          online
              ? 'Connected to ${viewModel.apiBaseUrl}'
              : 'Saved ${viewModel.apiBaseUrl} (server unreachable)',
        ),
      ),
    );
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
              // Account header card with editable avatar & pencil edit button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => AvatarZoomDialog.show(
                            context,
                            name: viewModel.currentDisplayName.isNotEmpty
                                ? viewModel.currentDisplayName
                                : viewModel.currentUsername,
                            color: AppPalette.blueLight,
                            imageBytes: viewModel.currentAvatarBytes,
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              UserAvatar(
                                name: viewModel.currentDisplayName.isNotEmpty
                                    ? viewModel.currentDisplayName
                                    : viewModel.currentUsername,
                                color: AppPalette.blueLight,
                                radius: 28,
                                imageBytes: viewModel.currentAvatarBytes,
                              ),
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: GestureDetector(
                                  onTap: () => _pickProfilePhoto(context),
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: c.accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                viewModel.currentDisplayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                viewModel.currentUsername,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textSubtle,
                                  ),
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
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: viewModel.currentUserIdCode),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Unique ID code copied'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.inputFill,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.badge_outlined,
                              size: 14,
                              color: c.accent,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'ID: ${viewModel.currentUserIdCode}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: c.textSubtle,
                            ),
                          ],
                        ),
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
                    title: const Text('Private Chat PIN'),
                    subtitle: Text(
                      'Set 4-digit PIN for private chats (or type /vault)',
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
                    leading: SettingIconBadge(
                      icon: viewModel.isFirestoreConnected
                          ? Icons.cloud_done_rounded
                          : Icons.dns_rounded,
                      color: viewModel.isFirestoreConnected ||
                              viewModel.wsConnected ||
                              viewModel.serverOnline
                          ? AppPalette.green
                          : AppPalette.orange,
                    ),
                    title: Text(
                      viewModel.isFirestoreConnected
                          ? 'Cloud Database'
                          : 'Server URL',
                    ),
                    subtitle: Text(
                      viewModel.isFirestoreConnected
                          ? 'Firebase Cloud Firestore · Real-time sync active'
                          : '${viewModel.apiBaseUrl} · ${viewModel.wsConnected ? 'Live' : viewModel.serverOnline ? 'Online' : 'Offline'}',
                      style: TextStyle(fontSize: 12, color: c.textSubtle),
                    ),
                    trailing: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: c.textSubtle,
                    ),
                    onTap: () => _showServerUrlDialog(context),
                  ),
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
    return Material(
      color: c.sidebar,
      borderRadius: BorderRadius.circular(14),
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

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.viewModel,
    required this.onPickPhoto,
  });

  final AppViewModel viewModel;
  final Future<void> Function(BuildContext context) onPickPhoto;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _handleController;
  late final TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.viewModel.currentDisplayName);
    _handleController = TextEditingController(
      text: widget.viewModel.currentUsername.replaceFirst(RegExp(r'^@'), ''),
    );
    _bioController = TextEditingController(text: widget.viewModel.currentBio);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _handleController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final vm = widget.viewModel;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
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
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => AvatarZoomDialog.show(
                        context,
                        name: _nameController.text.isNotEmpty
                            ? _nameController.text
                            : vm.currentUsername,
                        color: AppPalette.blueLight,
                        imageBytes: vm.currentAvatarBytes,
                      ),
                      child: UserAvatar(
                        name: _nameController.text.isNotEmpty
                            ? _nameController.text
                            : vm.currentUsername,
                        color: AppPalette.blueLight,
                        radius: 28,
                        imageBytes: vm.currentAvatarBytes,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              await widget.onPickPhoto(context);
                              if (mounted) setState(() {});
                            },
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 16,
                            ),
                            label: const Text('Change photo'),
                          ),
                          if (vm.currentAvatarBytes != null)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppPalette.red,
                              ),
                              onPressed: () {
                                vm.setProfileImage(null);
                                setState(() {});
                              },
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                              ),
                              label: const Text('Remove photo'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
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
                  controller: _handleController,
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
                  controller: _bioController,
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
                        final name = _nameController.text;
                        final handle = _handleController.text;
                        final bio = _bioController.text;
                        Navigator.pop(context);
                        vm.updateProfile(
                          displayName: name,
                          username: handle,
                          bio: bio,
                        );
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
  }
}

class _ApprovePairingDialog extends StatefulWidget {
  const _ApprovePairingDialog();

  @override
  State<_ApprovePairingDialog> createState() => _ApprovePairingDialogState();
}

class _ApprovePairingDialogState extends State<_ApprovePairingDialog> {
  final TextEditingController _idController = TextEditingController();

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Dialog(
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
                controller: _idController,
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
                        Navigator.pop(context, _idController.text.trim()),
                    child: const Text('Approve'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServerUrlDialog extends StatefulWidget {
  const _ServerUrlDialog({required this.initialUrl});

  final String initialUrl;

  @override
  State<_ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends State<_ServerUrlDialog> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Relay Server URL',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'On Linux use http://127.0.0.1:8080. On Android over Wi-Fi use your laptop LAN IP (e.g. http://192.168.1.10:8080).',
                style: TextStyle(fontSize: 12.5, color: c.textSubtle),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlController,
                decoration: InputDecoration(
                  hintText: 'http://192.168.1.10:8080',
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
                        Navigator.pop(context, _urlController.text.trim()),
                    child: const Text('Save & Connect'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
