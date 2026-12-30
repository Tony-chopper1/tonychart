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
    final c = TonyColors.of(context);
    final links = viewModel.shareLinksFor(thread.id);

    return SizedBox(
      width: 288,
      child: Column(
        children: [
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hairline)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 6),
                Text(
                  thread.isGroup ? 'Group Info' : 'Profile Info',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: onClose,
                  icon: Icon(Icons.close_rounded, color: c.textSubtle, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 20),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: () => AvatarZoomDialog.show(
                      context,
                      name: thread.title,
                      color: thread.avatarColor,
                      isGroup: thread.isGroup,
                    ),
                    child: UserAvatar(
                      name: thread.title,
                      color: thread.avatarColor,
                      radius: 44,
                      isOnline: thread.isOnline,
                      isGroup: thread.isGroup,
                      onlineBorderColor: c.sidebar,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  thread.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  thread.isGroup
                      ? '${thread.memberCount ?? 0} members'
                      : thread.isOnline
                          ? 'online'
                          : 'last seen recently',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSubtle, fontSize: 13),
                ),
                const SizedBox(height: 18),
                Divider(height: 1, color: c.hairline),
                _InfoRow(
                  icon: Icons.alternate_email_rounded,
                  title: thread.handle,
                  subtitle: 'Username',
                ),
                if (thread.description.isNotEmpty)
                  _InfoRow(
                    icon: Icons.info_outline_rounded,
                    title: thread.description,
                    subtitle: 'Bio',
                  ),
                _InfoRow(
                  icon: Icons.timer_outlined,
                  title: thread.disappearingTimer == null
                      ? 'Off'
                      : 'Auto-delete in ${_formatDuration(thread.disappearingTimer!)}',
                  subtitle: 'Disappearing messages',
                  onTap: onOpenShare,
                ),
                _InfoRow(
                  icon: thread.isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  title: thread.isPinned ? 'Pinned' : 'Pin chat',
                  subtitle: 'Keep at top of list',
                  onTap: () => viewModel.togglePin(thread.id),
                ),
                Divider(height: 20, color: c.hairline),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      SafetyIdenticon(
                        fingerprint: thread.safetyFingerprint,
                        size: 48,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Encryption Key',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            SelectableText(
                              thread.safetyFingerprint,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: c.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (links.isNotEmpty) ...[
                  Divider(height: 24, color: c.hairline),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Active share links',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final link in links.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: c.inputFill,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SelectableText(
                          link.url,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: c.textSubtle),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 14, color: c.textPrimary),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: c.textSubtle),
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
