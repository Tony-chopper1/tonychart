import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class ChatListPanel extends StatelessWidget {
  const ChatListPanel({
    super.key,
    required this.viewModel,
    required this.onChatSelected,
  });

  final AppViewModel viewModel;
  final ValueChanged<ChatThread> onChatSelected;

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
      MessageKind.stegoImage => 'Stego image (hidden message)',
      MessageKind.text => message.text,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);
    final threads = viewModel.visibleThreads;
    final vaultState = viewModel.vaultState;

    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          vaultState == VaultState.realUnlocked
                              ? 'Hidden Vault'
                              : vaultState == VaultState.decoyUnlocked
                                  ? 'Messages'
                                  : 'tonychart',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (vaultState == VaultState.realUnlocked)
                        const StatusPill(
                          label: 'Vault',
                          icon: Icons.visibility_off_rounded,
                          color: AppPalette.stealth,
                        )
                      else
                        const StatusPill(
                          label: 'E2EE',
                          icon: Icons.lock_rounded,
                          color: AppPalette.encrypted,
                        ),
                    ],
                  ),
                ),
                if (vaultState != VaultState.locked)
                  IconButton(
                    tooltip: 'Lock vault',
                    visualDensity: VisualDensity.compact,
                    onPressed: viewModel.lockVault,
                    icon: const Icon(Icons.lock_outline_rounded),
                  ),
                IconButton(
                  tooltip: viewModel.isDarkMode ? 'Light mode' : 'Dark mode',
                  visualDensity: VisualDensity.compact,
                  onPressed: viewModel.toggleTheme,
                  icon: Icon(
                    viewModel.isDarkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: TextField(
              onChanged: viewModel.setSearchQuery,
              decoration: const InputDecoration(
                hintText: 'Search chats, @handles, bots…',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
          ),
          if (vaultState == VaultState.locked)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: [
                  for (final entry in const [
                    (ChatFolder.all, 'All'),
                    (ChatFolder.personal, 'Personal'),
                    (ChatFolder.groups, 'Groups'),
                    (ChatFolder.bots, 'Bots'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: viewModel.activeFolder == entry.$1,
                        onSelected: (_) => viewModel.setFolder(entry.$1),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: threads.isEmpty
                ? Center(
                    child: Text(
                      'No matching chats',
                      style: TextStyle(color: colors.subtleText),
                    ),
                  )
                : ListView.builder(
                    itemCount: threads.length,
                    itemBuilder: (context, index) {
                      final thread = threads[index];
                      final lastMsg = viewModel.lastMessageFor(thread.id);
                      final selected = thread.id == viewModel.selectedChatId;

                      return Material(
                        color: selected
                            ? Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.14)
                            : Colors.transparent,
                        child: InkWell(
                          onTap: () => onChatSelected(thread),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                UserAvatar(
                                  name: thread.title,
                                  color: thread.avatarColor,
                                  radius: 23,
                                  isOnline: thread.isOnline,
                                  isBot: thread.isBot,
                                  isGroup: thread.isGroup,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (thread.isPinned) ...[
                                            Icon(
                                              Icons.push_pin_rounded,
                                              size: 13,
                                              color: colors.subtleText,
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Expanded(
                                            child: Text(
                                              thread.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          if (thread.disappearingTimer !=
                                              null) ...[
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.timer_outlined,
                                              size: 13,
                                              color: AppPalette.warning,
                                            ),
                                          ],
                                          const SizedBox(width: 6),
                                          if (lastMsg != null)
                                            Text(
                                              _formatTime(lastMsg.timestamp),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: thread.unreadCount > 0
                                                    ? Theme.of(context)
                                                        .colorScheme
                                                        .primary
                                                    : colors.subtleText,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _previewFor(lastMsg),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                color: colors.subtleText,
                                              ),
                                            ),
                                          ),
                                          if (thread.unreadCount > 0) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '${thread.unreadCount}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
