import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class BotsScreen extends StatefulWidget {
  const BotsScreen({super.key, required this.viewModel});

  final AppViewModel viewModel;

  @override
  State<BotsScreen> createState() => _BotsScreenState();
}

class _BotsScreenState extends State<BotsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _handleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  bool _privacyMode = true;

  @override
  void dispose() {
    _nameController.dispose();
    _handleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _openCreateDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.smart_toy_rounded, color: AppPalette.primary),
              SizedBox(width: 8),
              Text('Create E2EE Bot'),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Bot display name',
                    hintText: 'My Helper Bot',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _handleController,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixText: '@',
                    hintText: 'my_helper_bot',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'What does this bot do?',
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Privacy mode (recommended)'),
                  subtitle: const Text(
                    'Only receives /commands & @mentions in groups.',
                  ),
                  value: _privacyMode,
                  onChanged: (v) => setDialogState(() => _privacyMode = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (_nameController.text.trim().isEmpty ||
                    _handleController.text.trim().isEmpty) {
                  return;
                }
                widget.viewModel.createBot(
                  displayName: _nameController.text.trim(),
                  username: _handleController.text.trim(),
                  description: _descController.text.trim().isEmpty
                      ? 'Custom E2EE bot'
                      : _descController.text.trim(),
                  privacyModeEnabled: _privacyMode,
                );
                _nameController.clear();
                _handleController.clear();
                _descController.clear();
                Navigator.pop(context);
              },
              child: const Text('Mint Bot'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bots = widget.viewModel.bots;
    final colors = ChatBubbleColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bots & @BotFather'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _openCreateDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New Bot'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFF00A884),
                        child: Icon(Icons.smart_toy_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'E2EE Bot Platform (Phase 4 API preview)',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Each bot holds its own identity keypair for encrypted DMs and webhooks / WebSocket long-polling.',
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.subtleText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              for (final bot in bots)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: const CircleAvatar(
                      backgroundColor: AppPalette.primary,
                      child: Icon(Icons.memory_rounded, color: Colors.white),
                    ),
                    title: Row(
                      children: [
                        Text(
                          bot.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        StatusPill(
                          label: bot.privacyModeEnabled
                              ? 'Privacy ON'
                              : 'Full Access',
                          icon: Icons.verified_user_outlined,
                          color: bot.privacyModeEnabled
                              ? AppPalette.encrypted
                              : AppPalette.warning,
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${bot.username} · ${bot.description}'),
                          const SizedBox(height: 6),
                          SelectableText(
                            'Token: ${bot.tokenPreview} · Commands: ${bot.commands.join(', ')}',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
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
