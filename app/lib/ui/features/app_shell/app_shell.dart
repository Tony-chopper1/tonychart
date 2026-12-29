import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/breakpoints.dart';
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
          return AuthScreen(viewModel: vm);
        }

        if (vm.panicLocked) {
          return _PanicLockScreen(onUnlock: vm.clearPanicLock);
        }

        final mainBody = LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isCompact = width < Breakpoints.compact;

            if (isCompact) {
              return _buildCompactLayout(context, vm);
            }
            return _buildDesktopLayout(context, vm, width);
          },
        );

        if (!vm.privacyBlurEnabled) return mainBody;

        return Stack(
          children: [
            mainBody,
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.blur_on_rounded,
                              size: 40,
                              color: AppPalette.primary,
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
                              child: const Text('Resume Viewing'),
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

  Widget _buildDesktopLayout(
    BuildContext context,
    AppViewModel vm,
    double width,
  ) {
    final colors = ChatBubbleColors.of(context);
    final selectedIndex = vm.activeSection.index;
    final showInfo = vm.showInfoDrawer && width >= Breakpoints.medium;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: colors.rail,
            selectedIndex: selectedIndex,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (index) =>
                vm.setSection(AppSection.values[index]),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Icon(
                Icons.shield_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 28,
              ),
            ),
            destinations: [
              NavigationRailDestination(
                icon: Badge(
                  isLabelVisible: vm.totalUnreadCount > 0,
                  label: Text('${vm.totalUnreadCount}'),
                  child: const Icon(Icons.chat_bubble_outline_rounded),
                ),
                selectedIcon: const Icon(Icons.chat_bubble_rounded),
                label: const Text('Chats'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.smart_toy_outlined),
                selectedIcon: Icon(Icons.smart_toy_rounded),
                label: Text('Bots'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.qr_code_2_rounded),
                selectedIcon: Icon(Icons.qr_code_2_rounded),
                label: Text('QR Link'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.visibility_off_outlined),
                selectedIcon: Icon(Icons.visibility_off_rounded),
                label: Text('Vault'),
              ),
              const NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: Text('Settings'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: switch (vm.activeSection) {
              AppSection.chats => Row(
                  children: [
                    SizedBox(
                      width: width >= Breakpoints.expanded ? 340 : 300,
                      child: ChatListPanel(
                        viewModel: vm,
                        onChatSelected: (thread) => vm.selectChat(thread.id),
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: vm.selectedThread == null
                          ? const _EmptyConversationPane()
                          : ConversationView(
                              thread: vm.selectedThread!,
                              viewModel: vm,
                              onOpenShare: () =>
                                  _openShare(context, vm.selectedThread!),
                              onToggleInfo: vm.toggleInfoDrawer,
                            ),
                    ),
                    if (showInfo && vm.selectedThread != null) ...[
                      const VerticalDivider(width: 1),
                      ChatInfoDrawer(
                        thread: vm.selectedThread!,
                        viewModel: vm,
                        onOpenShare: () =>
                            _openShare(context, vm.selectedThread!),
                        onClose: vm.toggleInfoDrawer,
                      ),
                    ],
                  ],
                ),
              AppSection.bots => BotsScreen(viewModel: vm),
              AppSection.qrLink => QrLinkScreen(viewModel: vm),
              AppSection.vault => VaultScreen(viewModel: vm),
              AppSection.settings => SettingsScreen(viewModel: vm),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCompactLayout(BuildContext context, AppViewModel vm) {
    if (vm.activeSection == AppSection.chats &&
        _mobileChatOpen &&
        vm.selectedThread != null) {
      return ConversationView(
        thread: vm.selectedThread!,
        viewModel: vm,
        onBack: () => setState(() => _mobileChatOpen = false),
        onOpenShare: () => _openShare(context, vm.selectedThread!),
      );
    }

    return Scaffold(
      body: switch (vm.activeSection) {
        AppSection.chats => ChatListPanel(
            viewModel: vm,
            onChatSelected: (thread) {
              vm.selectChat(thread.id);
              setState(() => _mobileChatOpen = true);
            },
          ),
        AppSection.bots => BotsScreen(viewModel: vm),
        AppSection.qrLink => QrLinkScreen(viewModel: vm),
        AppSection.vault => VaultScreen(viewModel: vm),
        AppSection.settings => SettingsScreen(viewModel: vm),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: vm.activeSection.index,
        onDestinationSelected: (index) {
          setState(() => _mobileChatOpen = false);
          vm.setSection(AppSection.values[index]);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: vm.totalUnreadCount > 0,
              label: Text('${vm.totalUnreadCount}'),
              child: const Icon(Icons.chat_bubble_outline_rounded),
            ),
            selectedIcon: const Icon(Icons.chat_bubble_rounded),
            label: 'Chats',
          ),
          const NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy_rounded),
            label: 'Bots',
          ),
          const NavigationDestination(
            icon: Icon(Icons.qr_code_2_rounded),
            selectedIcon: Icon(Icons.qr_code_2_rounded),
            label: 'QR',
          ),
          const NavigationDestination(
            icon: Icon(Icons.visibility_off_outlined),
            selectedIcon: Icon(Icons.visibility_off_rounded),
            label: 'Vault',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _EmptyConversationPane extends StatelessWidget {
  const _EmptyConversationPane();

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, size: 48, color: colors.subtleText),
          const SizedBox(height: 10),
          Text(
            'Select a chat to start messaging',
            style: TextStyle(color: colors.subtleText, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _PanicLockScreen extends StatelessWidget {
  const _PanicLockScreen({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.gpp_good_rounded,
                  size: 48,
                  color: AppPalette.danger,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Panic Lock Activated',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'All chats and vault partitions are hidden.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onUnlock,
                  child: const Text('Unlock tonychart'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
