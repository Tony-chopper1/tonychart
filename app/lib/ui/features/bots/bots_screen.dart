import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class BotsScreen extends StatefulWidget {
  const BotsScreen({super.key, required this.viewModel, this.onBack});

  final AppViewModel viewModel;
  final VoidCallback? onBack;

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
    final c = TonyColors.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'New Bot',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Display name',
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
                      hintText: 'username_bot',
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
                    controller: _descController,
                    decoration: InputDecoration(
                      hintText: 'Short description',
                      filled: true,
                      fillColor: c.inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Privacy mode'),
                    subtitle: Text(
                      'Only reads /commands & @mentions in groups.',
                      style: TextStyle(fontSize: 12, color: c.textSubtle),
                    ),
                    value: _privacyMode,
                    onChanged: (v) => setDialogState(() => _privacyMode = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                        ),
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
                        child: const Text('Create'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final bots = widget.viewModel.bots;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: c.header,
        leading: widget.onBack != null
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: c.textSubtle),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('My Bots'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _openCreateDialog,
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('New Bot'),
            ),
          ),
        ],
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
              Container(
                decoration: BoxDecoration(
                  color: c.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < bots.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, indent: 68, color: c.hairline),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: const SettingIconBadge(
                          icon: Icons.smart_toy_rounded,
                          color: AppPalette.teal,
                          size: 40,
                        ),
                        title: Text(
                          bots[i].displayName,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${bots[i].username} · ${bots[i].description}\n${bots[i].tokenPreview}',
                          style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                        ),
                        isThreeLine: true,
                        trailing: Icon(
                          bots[i].privacyModeEnabled
                              ? Icons.verified_user_outlined
                              : Icons.public_rounded,
                          size: 18,
                          color: bots[i].privacyModeEnabled
                              ? AppPalette.green
                              : AppPalette.amber,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'Bots hold their own E2EE identity keypair and communicate via webhooks or WebSocket long-polling (Phase 4).',
                  style: TextStyle(fontSize: 12.5, color: c.textSubtle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
