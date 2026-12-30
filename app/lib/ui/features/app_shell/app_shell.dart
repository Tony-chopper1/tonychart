import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/breakpoints.dart';
import 'package:tonychart/ui/core/glass_surface.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';
import 'package:tonychart/ui/features/auth/auth_screen.dart';
import 'package:tonychart/ui/features/auth/qr_link_screen.dart';
import 'package:tonychart/ui/features/chats/chat_info_drawer.dart';
import 'package:tonychart/ui/features/chats/chat_list_panel.dart';
import 'package:tonychart/ui/features/chats/conversation_view.dart';
import 'package:tonychart/ui/features/media/media_screen.dart';
import 'package:tonychart/ui/features/settings/settings_screen.dart';
import 'package:tonychart/ui/features/share/temp_chats_screen.dart';
import 'package:tonychart/ui/features/share/time_share_dialog.dart';
import 'package:tonychart/ui/features/vault/vault_screen.dart';

class TonyChartAppShell extends StatefulWidget {
  const TonyChartAppShell({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<TonyChartAppShell> createState() => _TonyChartAppShellState();
}

class _TonyChartAppShellState extends State<TonyChartAppShell>
    with WidgetsBindingObserver {
  bool _mobileChatOpen = false;
  bool _backgroundBlurred = false;
  int _qrInitialTab = 1; // 0 = Scanner, 1 = My QR, 2 = Share Contact

  void _openQrTab(AppViewModel vm, int tab) {
    setState(() {
      _qrInitialTab = tab;
      _mobileChatOpen = false;
    });
    vm.setSection(AppSection.qrLink);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.viewModel.antiScreenshotEnabled) return;
    final shouldBlur = state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (_backgroundBlurred != shouldBlur && mounted) {
      setState(() => _backgroundBlurred = shouldBlur);
    }
  }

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

        final shell = CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(
              LogicalKeyboardKey.keyL,
              control: true,
              shift: true,
            ): vm.triggerPanicLock,
            const SingleActivator(
              LogicalKeyboardKey.keyL,
              meta: true,
              shift: true,
            ): vm.triggerPanicLock,
          },
          child: Focus(
            autofocus: true,
            child: LiquidBackdrop(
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
            ),
          ),
        );

        if (!vm.privacyBlurEnabled && !_backgroundBlurred) return shell;

        return Stack(
          children: [
            shell,
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.28),
                    child: Center(
                      child: GlassPanel(
                        radius: 22,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 22,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 32,
                              color: TonyColors.of(context).textPrimary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Privacy Blur',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.none,
                                color: TonyColors.of(context).textPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    TonyColors.of(context).selectedStart,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                setState(() => _backgroundBlurred = false);
                                vm.setPrivacyBlur(false);
                              },
                              child: const Text('Resume'),
                            ),
                          ],
                        ),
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
            // 1. Floating translucent Liquid Glass vertical capsule sidebar
            _GlassCapsuleRail(viewModel: vm),
            const SizedBox(width: 12),

            // 2. Floating rounded Chat List card
            SizedBox(
              width: listWidth,
              child: GlassPanel(
                child: ChatListPanel(
                  viewModel: vm,
                  onOpenMenu: () => vm.setSection(AppSection.settings),
                  onOpenVaultTrigger: () => vm.setSection(AppSection.vault),
                  onOpenQrScanner: () => _openQrTab(vm, 0),
                  onChatSelected: (thread) {
                    vm.setSection(AppSection.chats);
                    vm.selectChat(thread.id);
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),

            // 3. Floating rounded Active Chat / Screen card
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
                  AppSection.media => MediaScreen(
                      viewModel: vm,
                      onBack: () => vm.setSection(AppSection.chats),
                    ),
                  AppSection.tempChats => TempChatsScreen(
                      viewModel: vm,
                      onBack: () => vm.setSection(AppSection.chats),
                      onOpenedThread: (thread) {
                        vm.selectChat(thread.id);
                        vm.setSection(AppSection.chats);
                      },
                    ),
                  AppSection.qrLink => QrLinkScreen(
                      viewModel: vm,
                      initialTab: _qrInitialTab,
                      onBack: () => vm.setSection(AppSection.chats),
                      onContactAdded: (thread) {
                        vm.selectChat(thread.id);
                        vm.setSection(AppSection.chats);
                      },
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
    final hideBar = _mobileChatOpen && vm.activeSection == AppSection.chats;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Full-fit edge-to-edge screen inside SafeArea (no outer padding/clipping!)
          Positioned.fill(
            child: switch ((vm.activeSection, _mobileChatOpen)) {
              (AppSection.media, _) => MediaScreen(
                  viewModel: vm,
                  onBack: () => vm.setSection(AppSection.chats),
                ),
              (AppSection.tempChats, _) => TempChatsScreen(
                  viewModel: vm,
                  onBack: () => vm.setSection(AppSection.chats),
                  onOpenedThread: (thread) {
                    vm.selectChat(thread.id);
                    setState(() => _mobileChatOpen = true);
                    vm.setSection(AppSection.chats);
                  },
                ),
              (AppSection.qrLink, _) => QrLinkScreen(
                  viewModel: vm,
                  initialTab: _qrInitialTab,
                  onBack: () => vm.setSection(AppSection.chats),
                  onContactAdded: (thread) {
                    vm.selectChat(thread.id);
                    setState(() => _mobileChatOpen = true);
                    vm.setSection(AppSection.chats);
                  },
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
                  onOpenShare: () =>
                      _openShare(context, vm.selectedThread!),
                ),
              _ => ChatListPanel(
                  viewModel: vm,
                  bottomPadding: 92,
                  onOpenMenu: () => vm.setSection(AppSection.settings),
                  onOpenVaultTrigger: () => vm.setSection(AppSection.vault),
                  onOpenQrScanner: () => _openQrTab(vm, 0),
                  onChatSelected: (thread) {
                    vm.selectChat(thread.id);
                    setState(() => _mobileChatOpen = true);
                  },
                ),
            },
          ),

          // Floating iOS 26 / Telegram-style Liquid Glass bottom capsule
          if (!hideBar)
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: _MobileLiquidCapsuleBar(
                viewModel: vm,
                onSelect: (section) {
                  setState(() => _mobileChatOpen = false);
                  vm.setSection(section);
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Desktop vertical floating Liquid Glass capsule sidebar (Apple rounded radius).
class _GlassCapsuleRail extends StatefulWidget {
  const _GlassCapsuleRail({required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<_GlassCapsuleRail> createState() => _GlassCapsuleRailState();
}

class _GlassCapsuleRailState extends State<_GlassCapsuleRail> {
  double _gearTurns = 0.0;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final vm = widget.viewModel;
    final activeBlue =
        c.isDark ? const Color(0xFF5EB5F7) : const Color(0xFF2B88E5);
    final settingsSelected = vm.activeSection == AppSection.settings;

    return SizedBox(
      width: 78,
      child: _FrostedCapsuleSurface(
        radius: 24,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 7),
        child: Column(
          children: [
            _CapsuleNavItem(
              icon: vm.activeSection == AppSection.chats &&
                      vm.activeFolder == ChatFolder.all
                  ? Icons.chat_bubble_rounded
                  : Icons.chat_bubble_outline_rounded,
              label: 'Chats',
              badgeCount: vm.totalUnreadCount,
              activeColor: activeBlue,
              selected: vm.activeSection == AppSection.chats &&
                  vm.activeFolder == ChatFolder.all,
              onTap: () {
                vm.setSection(AppSection.chats);
                vm.setFolder(ChatFolder.all);
              },
            ),
            const SizedBox(height: 8),
            _CapsuleNavItem(
              icon: Icons.mark_chat_unread_outlined,
              label: 'Unread',
              activeColor: activeBlue,
              selected: vm.activeSection == AppSection.chats &&
                  vm.activeFolder == ChatFolder.unread,
              onTap: () {
                vm.setSection(AppSection.chats);
                vm.setFolder(ChatFolder.unread);
              },
            ),
            const SizedBox(height: 8),
            _CapsuleNavItem(
              icon: vm.activeSection == AppSection.media
                  ? Icons.perm_media_rounded
                  : Icons.perm_media_outlined,
              label: 'Media',
              activeColor: activeBlue,
              selected: vm.activeSection == AppSection.media,
              onTap: () => vm.setSection(AppSection.media),
            ),
            const SizedBox(height: 8),
            _CapsuleNavItem(
              icon: Icons.group_outlined,
              label: 'Groups',
              activeColor: activeBlue,
              selected: vm.activeSection == AppSection.chats &&
                  vm.activeFolder == ChatFolder.groups,
              onTap: () {
                vm.setSection(AppSection.chats);
                vm.setFolder(ChatFolder.groups);
              },
            ),
            const SizedBox(height: 8),
            _CapsuleNavItem(
              icon: vm.activeSection == AppSection.tempChats
                  ? Icons.hourglass_top_rounded
                  : Icons.hourglass_empty_rounded,
              label: 'Temp',
              activeColor: activeBlue,
              selected: vm.activeSection == AppSection.tempChats,
              onTap: () => vm.setSection(AppSection.tempChats),
            ),
            const SizedBox(height: 8),
            _CapsuleNavItem(
              icon: vm.activeSection == AppSection.qrLink
                  ? Icons.person_add_rounded
                  : Icons.person_add_outlined,
              label: 'Add',
              activeColor: activeBlue,
              selected: vm.activeSection == AppSection.qrLink,
              onTap: () => vm.setSection(AppSection.qrLink),
            ),
            const Spacer(),
            IconButton(
              tooltip: vm.isDarkMode ? 'Light mode' : 'Dark mode',
              onPressed: vm.toggleTheme,
              icon: Icon(
                vm.isDarkMode
                    ? Icons.wb_sunny_outlined
                    : Icons.nightlight_outlined,
                size: 19,
                color: c.textSubtle,
              ),
            ),
            const SizedBox(height: 2),
            // Gear-only Settings icon that smoothly rotates when touched (no label)
            Tooltip(
              message: 'Settings',
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  setState(() => _gearTurns += 0.5);
                  vm.setSection(AppSection.settings);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: settingsSelected
                        ? (c.isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0xFF9EB5CC).withValues(alpha: 0.22))
                        : Colors.transparent,
                  ),
                  child: Center(
                    child: AnimatedRotation(
                      turns: _gearTurns,
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        settingsSelected
                            ? Icons.settings_rounded
                            : Icons.settings_outlined,
                        size: 24,
                        color: settingsSelected ? activeBlue : c.textSubtle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mobile floating horizontal Liquid Glass bottom capsule bar with sliding lens.
class _MobileLiquidCapsuleBar extends StatelessWidget {
  const _MobileLiquidCapsuleBar({
    required this.viewModel,
    required this.onSelect,
  });

  final AppViewModel viewModel;
  final ValueChanged<AppSection> onSelect;

  int get _selectedIndex => switch (viewModel.activeSection) {
        AppSection.chats => 0,
        AppSection.media => 1,
        AppSection.tempChats => 2,
        AppSection.qrLink => 3,
        AppSection.settings || AppSection.vault => 4,
      };

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final activeBlue = c.isDark ? const Color(0xFF5EB5F7) : const Color(0xFF2B88E5);
    final idx = _selectedIndex;
    final alignX = -1.0 + (idx * 2.0 / 4.0);

    return _FrostedCapsuleSurface(
      radius: 36,
      height: 70,
      padding: const EdgeInsets.all(5),
      child: Stack(
        children: [
          // Smooth sliding translucent glass lens pill behind active item
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment(alignX, 0),
            child: FractionallySizedBox(
              widthFactor: 0.20,
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: c.isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : const Color(0xFF9EB5CC).withValues(alpha: 0.22),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _MobileCapsuleItem(
                  icon: idx == 0
                      ? Icons.chat_bubble_rounded
                      : Icons.chat_bubble_outline_rounded,
                  label: 'Chats',
                  badgeCount: viewModel.totalUnreadCount,
                  selected: idx == 0,
                  activeColor: activeBlue,
                  onTap: () => onSelect(AppSection.chats),
                ),
              ),
              Expanded(
                child: _MobileCapsuleItem(
                  icon: idx == 1
                      ? Icons.perm_media_rounded
                      : Icons.perm_media_outlined,
                  label: 'Media',
                  selected: idx == 1,
                  activeColor: activeBlue,
                  onTap: () => onSelect(AppSection.media),
                ),
              ),
              Expanded(
                child: _MobileCapsuleItem(
                  icon: idx == 2
                      ? Icons.hourglass_top_rounded
                      : Icons.hourglass_empty_rounded,
                  label: 'Temp',
                  selected: idx == 2,
                  activeColor: activeBlue,
                  onTap: () => onSelect(AppSection.tempChats),
                ),
              ),
              Expanded(
                child: _MobileCapsuleItem(
                  icon: idx == 3
                      ? Icons.person_add_rounded
                      : Icons.person_add_outlined,
                  label: 'Add',
                  selected: idx == 3,
                  activeColor: activeBlue,
                  onTap: () => onSelect(AppSection.qrLink),
                ),
              ),
              Expanded(
                child: _CapsuleAvatarItem(
                  username: viewModel.currentUsername,
                  label: 'Profile',
                  activeColor: activeBlue,
                  selected: idx == 4,
                  compact: true,
                  imageBytes: viewModel.currentAvatarBytes,
                  onTap: () => onSelect(AppSection.settings),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared frosted translucent liquid-glass stadium capsule container.
class _FrostedCapsuleSurface extends StatelessWidget {
  const _FrostedCapsuleSurface({
    required this.child,
    required this.radius,
    this.height,
    this.padding,
  });

  final Widget child;
  final double radius;
  final double? height;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final br = BorderRadius.circular(radius);

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: c.isDark
                ? Colors.black.withValues(alpha: 0.42)
                : const Color(0xFF1F3654).withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: br,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c.isDark
                    ? [
                        Colors.white.withValues(alpha: 0.11),
                        const Color(0xFF0A0A0D).withValues(alpha: 0.40),
                      ]
                    : [
                        const Color(0xFFEDF4F8).withValues(alpha: 0.42),
                        const Color(0xFFDDEAF2).withValues(alpha: 0.24),
                      ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _CapsuleNavItem extends StatelessWidget {
  const _CapsuleNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final fg = selected ? activeColor : c.textPrimary.withValues(alpha: 0.78);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected
              ? (c.isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : const Color(0xFF9EB5CC).withValues(alpha: 0.22))
              : Colors.transparent,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 22, color: fg),
                if (badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 17),
                      height: 17,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: activeColor,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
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
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileCapsuleItem extends StatelessWidget {
  const _MobileCapsuleItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final fg = selected ? activeColor : c.textPrimary.withValues(alpha: 0.82);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 23, color: fg),
              if (badgeCount > 0)
                Positioned(
                  right: -9,
                  top: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: activeColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _CapsuleAvatarItem extends StatelessWidget {
  const _CapsuleAvatarItem({
    required this.username,
    required this.label,
    required this.activeColor,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.imageBytes,
  });

  final String username;
  final String label;
  final Color activeColor;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final Uint8List? imageBytes;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final fg = selected ? activeColor : c.textPrimary.withValues(alpha: 0.82);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 0 : 6),
        decoration: !compact && selected
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: c.isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : const Color(0xFF9EB5CC).withValues(alpha: 0.22),
              )
            : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(
              name: username,
              color: selected ? activeColor : AppPalette.slate,
              radius: compact ? 12 : 16,
              imageBytes: imageBytes,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10.5 : 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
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
