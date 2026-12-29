import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class ChatListPanel extends StatefulWidget {
  const ChatListPanel({
    super.key,
    required this.viewModel,
    required this.onChatSelected,
    required this.onOpenMenu,
    required this.onOpenVaultTrigger,
  });

  final AppViewModel viewModel;
  final ValueChanged<ChatThread> onChatSelected;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenVaultTrigger;

  @override
  State<ChatListPanel> createState() => _ChatListPanelState();
}

class _ChatListPanelState extends State<ChatListPanel> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    if (now.difference(time).inHours < 24 && now.day == time.day) {
      return DateFormat('HH:mm').format(time);
    }
    if (now.difference(time).inDays < 7) {
      return DateFormat('EEE').format(time);
    }
    return DateFormat('MMM d').format(time);
  }

  String _previewFor(ChatMessage? message) {
    if (message == null) return 'No messages yet';
    return switch (message.kind) {
      MessageKind.sticker => '${message.stickerEmoji ?? '🔐'} Sticker',
      MessageKind.gif => 'GIF · ${message.gifTag ?? 'animation'}',
      MessageKind.stegoImage => 'Photo (hidden note)',
      MessageKind.text => message.text,
    };
  }

  void _onSearchChanged(String value) {
    if (value.trim().toLowerCase() == '/vault') {
      _searchController.clear();
      widget.viewModel.setSearchQuery('');
      widget.onOpenVaultTrigger();
      return;
    }
    widget.viewModel.setSearchQuery(value);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final c = TonyColors.of(context);
    final threads = vm.visibleThreads;
    final vaultState = vm.vaultState;

    return ColoredBox(
      color: c.sidebar,
      child: Column(
        children: [
          // Top bar: hamburger menu + rounded search pill (classic Telegram Desktop)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 12, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Menu',
                  onPressed: widget.onOpenMenu,
                  icon: Icon(Icons.menu_rounded, color: c.textSubtle, size: 22),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: c.inputFill,
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      style: TextStyle(fontSize: 14, color: c.textPrimary),
                      decoration: InputDecoration(
                        hintText: vaultState == VaultState.realUnlocked
                            ? 'Search vault…'
                            : 'Search',
                        hintStyle: TextStyle(color: c.textSubtle, fontSize: 14),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: c.textSubtle,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 9),
                      ),
                    ),
                  ),
                ),
                if (vaultState != VaultState.locked) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Lock vault',
                    onPressed: vm.lockVault,
                    icon: const Icon(
                      Icons.lock_outline_rounded,
                      size: 20,
                      color: AppPalette.violet,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Underlined Telegram-style folder tabs
          if (vaultState == VaultState.locked)
            Container(
              height: 36,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.hairline)),
              ),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final entry in const [
                    (ChatFolder.all, 'All'),
                    (ChatFolder.personal, 'Personal'),
                    (ChatFolder.groups, 'Groups'),
                    (ChatFolder.bots, 'Bots'),
                  ])
                    _FolderTab(
                      label: entry.$2,
                      selected: vm.activeFolder == entry.$1,
                      onTap: () => vm.setFolder(entry.$1),
                    ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: vaultState == VaultState.realUnlocked
                    ? AppPalette.violet.withValues(alpha: 0.14)
                    : c.hover,
                border: Border(bottom: BorderSide(color: c.hairline)),
              ),
              child: Text(
                vaultState == VaultState.realUnlocked
                    ? 'Hidden Vault Unlocked'
                    : 'Messages',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: vaultState == VaultState.realUnlocked
                      ? AppPalette.violet
                      : c.textSubtle,
                ),
              ),
            ),

          // Thread list
          Expanded(
            child: threads.isEmpty
                ? Center(
                    child: Text(
                      'No chats found',
                      style: TextStyle(color: c.textSubtle, fontSize: 13.5),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: threads.length,
                    itemBuilder: (context, index) {
                      final thread = threads[index];
                      final lastMsg = vm.lastMessageFor(thread.id);
                      final selected = thread.id == vm.selectedChatId &&
                          MediaQuery.sizeOf(context).width >= 680;

                      return _ChatRowTile(
                        thread: thread,
                        lastMessage: lastMsg,
                        preview: _previewFor(lastMsg),
                        timeLabel: lastMsg != null
                            ? _formatTime(lastMsg.timestamp)
                            : '',
                        selected: selected,
                        onTap: () => widget.onChatSelected(thread),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FolderTab extends StatelessWidget {
  const _FolderTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? c.accent : c.textSubtle,
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 2.5,
              width: selected ? 26 : 0,
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatRowTile extends StatefulWidget {
  const _ChatRowTile({
    required this.thread,
    required this.lastMessage,
    required this.preview,
    required this.timeLabel,
    required this.selected,
    required this.onTap,
  });

  final ChatThread thread;
  final ChatMessage? lastMessage;
  final String preview;
  final String timeLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ChatRowTile> createState() => _ChatRowTileState();
}

class _ChatRowTileState extends State<_ChatRowTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final selected = widget.selected;
    final thread = widget.thread;

    final titleColor = selected ? c.onSelectedChat : c.textPrimary;
    final subColor =
        selected ? c.onSelectedChat.withValues(alpha: 0.85) : c.textSubtle;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Material(
          color: selected
              ? c.selectedChat
              : _hovered
                  ? c.hover
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  UserAvatar(
                    name: thread.title,
                    color: thread.avatarColor,
                    radius: 25,
                    isOnline: thread.isOnline,
                    isBot: thread.isBot,
                    isGroup: thread.isGroup,
                    onlineBorderColor: selected ? c.selectedChat : c.sidebar,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      thread.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14.5,
                                        color: titleColor,
                                      ),
                                    ),
                                  ),
                                  if (thread.disappearingTimer != null) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.timer_outlined,
                                      size: 13,
                                      color: selected
                                          ? c.onSelectedChat
                                              .withValues(alpha: 0.8)
                                          : c.textSubtle,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (widget.lastMessage?.isOutgoing ?? false) ...[
                              Icon(
                                Icons.done_all_rounded,
                                size: 15,
                                color: selected ? c.onSelectedChat : c.accent,
                              ),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              widget.timeLabel,
                              style: TextStyle(fontSize: 11.5, color: subColor),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13.5, color: subColor),
                              ),
                            ),
                            if (thread.unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                constraints: const BoxConstraints(minWidth: 21),
                                height: 21,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: selected ? Colors.white : c.accent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${thread.unreadCount}',
                                  style: TextStyle(
                                    color:
                                        selected ? c.selectedChat : Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ] else if (thread.isPinned) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.push_pin_rounded,
                                size: 15,
                                color: subColor.withValues(alpha: 0.75),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
