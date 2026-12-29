import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/breakpoints.dart';
import 'package:tonychart/ui/core/chat_wallpaper.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';
import 'package:tonychart/ui/features/auth/auth_screen.dart';
import 'package:tonychart/ui/features/auth/qr_link_screen.dart';
import 'package:tonychart/ui/features/bots/bots_screen.dart';
import 'package:tonychart/ui/features/chats/chat_info_drawer.dart';
import 'package:tonychart/ui/features/chats/chat_list_panel.dart';
import 'package:tonychart/ui/features/chats/conversation_view.dart';
import 'package:tonychart/ui/features/settings/settings_screen.dart';
import 'package:tonychart/ui/features/share/time_share_dialog.dart';
import 'package:tonychart/ui/features/vault/vault_screen.dart';

class TonyChartAppShell extends StatefulWidget {
  const TonyChartAppShell({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<TonyChartAppShell> createState() => _TonyChartAppShellState();
}

class _TonyChartAppShellState extends State<TonyChartAppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _mobileChatOpen = false;

  void _openShare(BuildContext context, ChatThread thread) {
    TimeShareDialog.show(context, thread: thread, viewModel: widget.viewModel);
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _navigateSection(AppSection section) {
    Navigator.of(context).maybePop(); // close drawer if open
    widget.viewModel.setSection(section);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        if (!vm.isAuthenticated) {
          return AuthScreen(viewModel: vm);
        }

        if (vm.panicLocked) {
          return _PanicLockScreen(onUnlock: vm.clearPanicLock);
        }

        final shell = LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isCompact = width < Breakpoints.compact;

            return Scaffold(
              key: _scaffoldKey,
              drawer: _TelegramDrawer(
                viewModel: vm,
                onSelectSection: _navigateSection,
              ),
              body: isCompact
                  ? _buildCompactBody(context, vm)
                  : _buildDesktopBody(context, vm, width),
            );
          },
        );

        if (!vm.privacyBlurEnabled) return shell;

        return Stack(
          children: [
            shell,
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: TonyColors.of(context).sidebar,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.blur_on_rounded,
                            size: 40,
                            color: TonyColors.of(context).accent,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Privacy Blur Active',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => vm.setPrivacyBlur(false),
                            child: const Text('Resume'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDesktopBody(
    BuildContext context,
    AppViewModel vm,
    double width,
  ) {
    final c = TonyColors.of(context);
    final sidebarWidth = width >= Breakpoints.expanded ? 348.0 : 308.0;
    final showInfo = vm.activeSection == AppSection.chats &&
        vm.showInfoDrawer &&
        width >= Breakpoints.medium &&
        vm.selectedThread != null;

    return Row(
      children: [
        SizedBox(
          width: sidebarWidth,
          child: ChatListPanel(
            viewModel: vm,
            onOpenMenu: _openDrawer,
            onOpenVaultTrigger: () => vm.setSection(AppSection.vault),
            onChatSelected: (thread) {
              vm.setSection(AppSection.chats);
              vm.selectChat(thread.id);
            },
          ),
        ),
        Container(width: 1, color: c.hairline),
        Expanded(
          child: switch (vm.activeSection) {
            AppSection.chats => vm.selectedThread == null
                ? const _EmptyConversationPane()
                : ConversationView(
                    thread: vm.selectedThread!,
                    viewModel: vm,
                    onOpenShare: () => _openShare(context, vm.selectedThread!),
                    onToggleInfo: vm.toggleInfoDrawer,
                  ),
            AppSection.bots => BotsScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            AppSection.qrLink => QrLinkScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            AppSection.vault => VaultScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            AppSection.settings => SettingsScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
          },
        ),
        if (showInfo) ...[
          Container(width: 1, color: c.hairline),
          ChatInfoDrawer(
            thread: vm.selectedThread!,
            viewModel: vm,
            onOpenShare: () => _openShare(context, vm.selectedThread!),
            onClose: vm.toggleInfoDrawer,
          ),
        ],
      ],
    );
  }

  Widget _buildCompactBody(BuildContext context, AppViewModel vm) {
    if (vm.activeSection != AppSection.chats) {
      void goBack() => vm.setSection(AppSection.chats);
      return switch (vm.activeSection) {
        AppSection.bots => BotsScreen(viewModel: vm, onBack: goBack),
        AppSection.qrLink => QrLinkScreen(viewModel: vm, onBack: goBack),
        AppSection.vault => VaultScreen(viewModel: vm, onBack: goBack),
        AppSection.settings => SettingsScreen(viewModel: vm, onBack: goBack),
        AppSection.chats => const SizedBox.shrink(),
      };
    }

    if (_mobileChatOpen && vm.selectedThread != null) {
      return ConversationView(
        thread: vm.selectedThread!,
        viewModel: vm,
        onBack: () => setState(() => _mobileChatOpen = false),
        onOpenShare: () => _openShare(context, vm.selectedThread!),
      );
    }

    return ChatListPanel(
      viewModel: vm,
      onOpenMenu: _openDrawer,
      onOpenVaultTrigger: () => vm.setSection(AppSection.vault),
      onChatSelected: (thread) {
        vm.selectChat(thread.id);
        setState(() => _mobileChatOpen = true);
      },
    );
  }
}

class _TelegramDrawer extends StatelessWidget {
  const _TelegramDrawer({
    required this.viewModel,
    required this.onSelectSection,
  });

  final AppViewModel viewModel;
  final ValueChanged<AppSection> onSelectSection;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);

    return Drawer(
      width: 288,
      backgroundColor: c.sidebar,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          children: [
            // Account header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserAvatar(
                        name: viewModel.currentUsername,
                        color: AppPalette.blueLight,
                        radius: 28,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: viewModel.isDarkMode
                            ? 'Switch to light mode'
                            : 'Switch to dark mode',
                        onPressed: viewModel.toggleTheme,
                        icon: Icon(
                          viewModel.isDarkMode
                              ? Icons.wb_sunny_outlined
                              : Icons.nightlight_round,
                          color: c.textSubtle,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'tonychart',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    viewModel.currentUsername,
                    style: TextStyle(fontSize: 13, color: c.textSubtle),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.hairline),
            const SizedBox(height: 6),
            _DrawerItem(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Chats',
              selected: viewModel.activeSection == AppSection.chats,
              onTap: () => onSelectSection(AppSection.chats),
            ),
            _DrawerItem(
              icon: Icons.smart_toy_outlined,
              label: 'My Bots',
              selected: viewModel.activeSection == AppSection.bots,
              onTap: () => onSelectSection(AppSection.bots),
            ),
            _DrawerItem(
              icon: Icons.qr_code_2_rounded,
              label: 'Link Desktop (QR)',
              selected: viewModel.activeSection == AppSection.qrLink,
              onTap: () => onSelectSection(AppSection.qrLink),
            ),
            _DrawerItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              selected: viewModel.activeSection == AppSection.settings,
              onTap: () => onSelectSection(AppSection.settings),
            ),
            Divider(height: 16, color: c.hairline),
            _DrawerItem(
              icon: Icons.warning_amber_rounded,
              label: 'Panic Lock',
              color: AppPalette.red,
              onTap: () {
                Navigator.of(context).maybePop();
                viewModel.triggerPanicLock();
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Row(
                children: [
                  Icon(Icons.lock_rounded, size: 13, color: c.textSubtle),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'End-to-end encrypted · v0.1.0',
                      style: TextStyle(fontSize: 11.5, color: c.textSubtle),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final fg = color ?? (selected ? c.accent : c.textPrimary);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(icon, color: color ?? (selected ? c.accent : c.textSubtle), size: 21),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: fg,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _EmptyConversationPane extends StatelessWidget {
  const _EmptyConversationPane();

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return ChatWallpaper(
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: c.datePill,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'Select a chat to start messaging',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _PanicLockScreen extends StatelessWidget {
  const _PanicLockScreen({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Scaffold(
      backgroundColor: c.surfaceSheet,
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: c.sidebar,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.gpp_good_rounded, size: 46, color: AppPalette.red),
              const SizedBox(height: 12),
              Text(
                'Locked',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'All chats and vault partitions are hidden.',
                style: TextStyle(fontSize: 13, color: c.textSubtle),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: onUnlock,
                child: const Text('Unlock'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
