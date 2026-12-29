import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/breakpoints.dart';
import 'package:tonychart/ui/core/glass_surface.dart';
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
  bool _mobileChatOpen = false;

  void _openShare(BuildContext context, ChatThread thread) {
    TimeShareDialog.show(context, thread: thread, viewModel: widget.viewModel);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        if (!vm.isAuthenticated) {
          return LiquidBackdrop(child: AuthScreen(viewModel: vm));
        }

        if (vm.panicLocked) {
          return LiquidBackdrop(
            child: _PanicLockScreen(onUnlock: vm.clearPanicLock),
          );
        }

        final shell = LiquidBackdrop(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final isCompact = width < Breakpoints.compact;

                if (isCompact) {
                  return _buildCompactBody(context, vm);
                }
                return _buildDesktopBody(context, vm, width);
              },
            ),
          ),
        );

        if (!vm.privacyBlurEnabled) return shell;

        return Stack(
          children: [
            shell,
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.35),
                  child: Center(
                    child: GlassPanel(
                      padding: const EdgeInsets.all(24),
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
    final listWidth = width >= Breakpoints.expanded ? 344.0 : 308.0;
    final showInfo = vm.activeSection == AppSection.chats &&
        vm.showInfoDrawer &&
        width >= Breakpoints.medium &&
        vm.selectedThread != null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // 1. Detached slim vertical frosted icon rail
            _GlassRail(viewModel: vm),
            const SizedBox(width: 12),

            // 2. Detached floating rounded Chat List card
            SizedBox(
              width: listWidth,
              child: GlassPanel(
                child: ChatListPanel(
                  viewModel: vm,
                  onOpenMenu: () => vm.setSection(AppSection.settings),
                  onOpenVaultTrigger: () => vm.setSection(AppSection.vault),
                  onChatSelected: (thread) {
                    vm.setSection(AppSection.chats);
                    vm.selectChat(thread.id);
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),

            // 3. Detached floating rounded Active Chat / Screen card
            Expanded(
              child: GlassPanel(
                child: switch (vm.activeSection) {
                  AppSection.chats => vm.selectedThread == null
                      ? const _EmptyConversationPane()
                      : ConversationView(
                          thread: vm.selectedThread!,
                          viewModel: vm,
                          onOpenShare: () =>
                              _openShare(context, vm.selectedThread!),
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
            ),

            if (showInfo) ...[
              const SizedBox(width: 12),
              GlassPanel(
                child: ChatInfoDrawer(
                  thread: vm.selectedThread!,
                  viewModel: vm,
                  onOpenShare: () => _openShare(context, vm.selectedThread!),
                  onClose: vm.toggleInfoDrawer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCompactBody(BuildContext context, AppViewModel vm) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
        child: GlassPanel(
          radius: 22,
          child: switch ((vm.activeSection, _mobileChatOpen)) {
            (AppSection.bots, _) => BotsScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            (AppSection.qrLink, _) => QrLinkScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            (AppSection.vault, _) => VaultScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            (AppSection.settings, _) => SettingsScreen(
                viewModel: vm,
                onBack: () => vm.setSection(AppSection.chats),
              ),
            (AppSection.chats, true) when vm.selectedThread != null =>
              ConversationView(
                thread: vm.selectedThread!,
                viewModel: vm,
                onBack: () => setState(() => _mobileChatOpen = false),
                onOpenShare: () => _openShare(context, vm.selectedThread!),
              ),
            _ => ChatListPanel(
                viewModel: vm,
                onOpenMenu: () => vm.setSection(AppSection.settings),
                onOpenVaultTrigger: () => vm.setSection(AppSection.vault),
                onChatSelected: (thread) {
                  vm.selectChat(thread.id);
                  setState(() => _mobileChatOpen = true);
                },
              ),
          },
        ),
      ),
      bottomNavigationBar: _mobileChatOpen && vm.activeSection == AppSection.chats
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: GlassPanel(
                radius: 22,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MobileDockButton(
                      icon: Icons.chat_bubble_rounded,
                      label: 'All',
                      selected: vm.activeSection == AppSection.chats,
                      badge: vm.totalUnreadCount,
                      onTap: () => vm.setSection(AppSection.chats),
                    ),
                    _MobileDockButton(
                      icon: Icons.smart_toy_outlined,
                      label: 'Bots',
                      selected: vm.activeSection == AppSection.bots,
                      onTap: () => vm.setSection(AppSection.bots),
                    ),
                    _MobileDockButton(
                      icon: Icons.qr_code_2_rounded,
                      label: 'QR',
                      selected: vm.activeSection == AppSection.qrLink,
                      onTap: () => vm.setSection(AppSection.qrLink),
                    ),
                    _MobileDockButton(
                      icon: Icons.settings_outlined,
                      label: 'Settings',
                      selected: vm.activeSection == AppSection.settings,
                      onTap: () => vm.setSection(AppSection.settings),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _GlassRail extends StatelessWidget {
  const _GlassRail({required this.viewModel});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final vm = viewModel;

    return SizedBox(
      width: 72,
      child: GlassPanel(
        radius: 26,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            // User avatar
            Tooltip(
              message: vm.currentUsername,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => vm.setSection(AppSection.settings),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.panelBorder, width: 1.5),
                  ),
                  child: UserAvatar(
                    name: vm.currentUsername,
                    color: AppPalette.slate,
                    radius: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _RailItem(
              icon: Icons.chat_bubble_rounded,
              label: 'All',
              selected: vm.activeSection == AppSection.chats &&
                  vm.activeFolder == ChatFolder.all,
              onTap: () {
                vm.setSection(AppSection.chats);
                vm.setFolder(ChatFolder.all);
              },
            ),
            const SizedBox(height: 10),
            _RailItem(
              icon: Icons.mark_chat_unread_outlined,
              label: 'Unread',
              badgeCount: vm.totalUnreadCount,
              selected: vm.activeSection == AppSection.chats &&
                  vm.activeFolder == ChatFolder.unread,
              onTap: () {
                vm.setSection(AppSection.chats);
                vm.setFolder(ChatFolder.unread);
              },
            ),
            const SizedBox(height: 10),
            _RailItem(
              icon: Icons.smart_toy_outlined,
              label: 'Bots',
              selected: vm.activeSection == AppSection.bots,
              onTap: () => vm.setSection(AppSection.bots),
            ),
            const SizedBox(height: 10),
            _RailItem(
              icon: Icons.group_outlined,
              label: 'Groups',
              selected: vm.activeSection == AppSection.chats &&
                  vm.activeFolder == ChatFolder.groups,
              onTap: () {
                vm.setSection(AppSection.chats);
                vm.setFolder(ChatFolder.groups);
              },
            ),
            const SizedBox(height: 10),
            _RailItem(
              icon: Icons.qr_code_2_rounded,
              label: 'QR',
              selected: vm.activeSection == AppSection.qrLink,
              onTap: () => vm.setSection(AppSection.qrLink),
            ),
            const Spacer(),
            IconButton(
              tooltip: vm.isDarkMode ? 'Light glass' : 'Dark glass',
              onPressed: vm.toggleTheme,
              icon: Icon(
                vm.isDarkMode
                    ? Icons.wb_sunny_outlined
                    : Icons.nightlight_outlined,
                size: 19,
                color: c.textSubtle,
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => vm.setSection(AppSection.settings),
              icon: Icon(
                Icons.settings_outlined,
                size: 20,
                color: vm.activeSection == AppSection.settings
                    ? c.accent
                    : c.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: [
                            c.selectedStart.withValues(alpha: 0.78),
                            c.selectedEnd.withValues(alpha: 0.90),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(18),
                  border: selected
                      ? Border.all(
                          color: Colors.white.withValues(alpha: 0.56),
                          width: 1.3,
                        )
                      : null,
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: c.selectedEnd.withValues(alpha: 0.30),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (selected)
                      Positioned(
                        top: 2.5,
                        left: 9,
                        right: 9,
                        height: 14,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.52),
                                  Colors.white.withValues(alpha: 0.02),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Icon(
                      icon,
                      size: 20,
                      color: selected ? Colors.white : c.textSubtle,
                    ),
                  ],
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppPalette.sageBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.sageText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? c.textPrimary : c.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileDockButton extends StatelessWidget {
  const _MobileDockButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(colors: [c.selectedStart, c.selectedEnd])
              : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Badge(
              isLabelVisible: badge > 0 && !selected,
              label: Text('$badge'),
              child: Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : c.textSubtle,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyConversationPane extends StatelessWidget {
  const _EmptyConversationPane();

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return ChatMeshCanvas(
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: c.datePill,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            'Select a chat to start messaging',
            style: TextStyle(
              color: c.datePillText,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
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
      backgroundColor: Colors.transparent,
      body: Center(
        child: GlassPanel(
          padding: const EdgeInsets.all(28),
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
                  backgroundColor: c.selectedStart,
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
