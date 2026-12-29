import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class ChatInfoDrawer extends StatelessWidget {
  const ChatInfoDrawer({
    super.key,
    required this.thread,
    required this.viewModel,
    required this.onOpenShare,
    required this.onClose,
  });

  final ChatThread thread;
  final AppViewModel viewModel;
  final VoidCallback onOpenShare;
  final VoidCallback onClose;

  String _formatDuration(Duration d) {
    if (d.inDays >= 1) return '${d.inDays}d';
    if (d.inHours >= 1) return '${d.inHours}h';
    return '${d.inMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChatBubbleColors.of(context);
    final links = viewModel.shareLinksFor(thread.id);

    return Container(
      width: 290,
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                Text(
                  'Chat Info',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: UserAvatar(
                    name: thread.title,
                    color: thread.avatarColor,
                    radius: 38,
                    isOnline: thread.isOnline,
                    isBot: thread.isBot,
                    isGroup: thread.isGroup,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  thread.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  thread.handle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.subtleText, fontSize: 13),
                ),
                const SizedBox(height: 12),
                if (thread.description.isNotEmpty)
                  Text(
                    thread.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13),
                  ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              size: 16,
                              color: AppPalette.encrypted,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Safety Fingerprint',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          thread.safetyFingerprint,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Disappearing timer'),
                  subtitle: Text(
                    thread.disappearingTimer == null
                        ? 'Off'
                        : 'Auto-delete after ${_formatDuration(thread.disappearingTimer!)}',
                  ),
                  trailing: TextButton(
                    onPressed: onOpenShare,
                    child: const Text('Configure'),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    thread.isPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                  ),
                  title: Text(thread.isPinned ? 'Unpin chat' : 'Pin chat'),
                  onTap: () => viewModel.togglePin(thread.id),
                ),
                const Divider(height: 24),
                Text(
                  'Recent Time-Based Shares (${links.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 8),
                if (links.isEmpty)
                  Text(
                    'No active links yet. Create an expiring invite or #key snapshot.',
                    style: TextStyle(fontSize: 12.5, color: colors.subtleText),
                  )
                else
                  for (final link in links.take(3))
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              link.mode.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              link.url,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
