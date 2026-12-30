import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/glass_surface.dart';
import 'package:tonychart/ui/core/shared_widgets.dart';

class ChatListPanel extends StatefulWidget {
  const ChatListPanel({
    super.key,
    required this.viewModel,
    required this.onChatSelected,
    required this.onOpenMenu,
    required this.onOpenVaultTrigger,
    this.onOpenQrScanner,
    this.bottomPadding = 8,
  });

  final AppViewModel viewModel;
  final ValueChanged<ChatThread> onChatSelected;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenVaultTrigger;
  final VoidCallback? onOpenQrScanner;
  final double bottomPadding;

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
      MessageKind.image =>
        message.text.isNotEmpty ? 'Photo · ${message.text}' : 'Photo',
      MessageKind.sticker => '${message.stickerEmoji ?? '🔐'} Sticker',
      MessageKind.gif => 'GIF · ${message.gifTag ?? 'animation'}',
      MessageKind.stegoImage => 'Photo · hidden note',
      MessageKind.file => message.text,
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

  Future<void> _openNewChatDialog() async {
    final result = await showDialog<({String name, String handle, bool isGroup})>(
      context: context,
      builder: (_) => _NewChatDialog(onOpenQrScanner: widget.onOpenQrScanner),
    );

    if (result == null || !mounted) return;
    final parsed = widget.viewModel.parseContactInput(result.handle);
    if (parsed != null && !result.isGroup) {
      final thread = widget.viewModel.addContactFromQrOrId(result.handle);
      if (thread != null) widget.onChatSelected(thread);
    } else if (result.name.isNotEmpty) {
      final thread = widget.viewModel.createNewChat(
        title: result.name,
        handle: result.handle,
        isGroup: result.isGroup,
      );
      widget.onChatSelected(thread);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final c = TonyColors.of(context);
    final threads = vm.visibleThreads;
    final vaultState = vm.vaultState;
    final unreadThreads = threads.where((t) => t.unreadCount > 0).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand header: custom TonyChart logo + title + New Chat pill
          Row(
            children: [
              GestureDetector(
                onTap: widget.onOpenMenu,
                child: Image.asset(
                  'assets/logo.png',
                  width: 42,
                  height: 42,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vaultState == VaultState.realUnlocked
                          ? 'Hidden Vault'
                          : 'Tonychart',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      vaultState == VaultState.realUnlocked
                          ? 'Private partition'
                          : '$unreadThreads unread threads',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: c.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              if (vaultState != VaultState.locked)
                IconButton(
                  tooltip: 'Lock vault',
                  onPressed: vm.lockVault,
                  icon: const Icon(
                    Icons.lock_outline_rounded,
                    size: 19,
                    color: AppPalette.violet,
                  ),
                )
              else
                _NewChatButton(onTap: _openNewChatDialog),
            ],
          ),
          const SizedBox(height: 12),

          // Rounded frosted search bar
          Container(
            height: 39,
            decoration: BoxDecoration(
              color: c.inputFill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.cardBorder),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: TextStyle(fontSize: 13.5, color: c.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search chats, @handles…',
                hintStyle: TextStyle(color: c.textSubtle, fontSize: 13),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: c.textSubtle,
                ),
                suffixIcon: Icon(
                  Icons.tune_rounded,
                  size: 17,
                  color: c.textSubtle,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),

          // Horizontal stories / quick-access avatars strip
          if (vaultState == VaultState.locked && threads.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: threads.length.clamp(0, 6),
                separatorBuilder: (_, _) => const SizedBox(width: 11),
                itemBuilder: (context, index) {
                  final t = threads[index];
                  final shortName = t.title.split(' ').first;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => widget.onChatSelected(t),
                    child: SizedBox(
                      width: 48,
                      child: Column(
                        children: [
                          UserAvatar(
                            name: t.title,
                            color: t.avatarColor,
                            radius: 21,
                            isGroup: t.isGroup,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            shortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (vaultState == VaultState.locked) ...[
            const SizedBox(height: 10),
            // Segmented rounded pill tab bar (All | Unread | Groups | Media)
            _SegmentedFilterPillBar(
              activeFolder: vm.activeFolder,
              isMediaActive: vm.activeSection == AppSection.media,
              onSelectFolder: (folder) {
                vm.setSection(AppSection.chats);
                vm.setFolder(folder);
              },
              onOpenMedia: () => vm.setSection(AppSection.media),
            ),
          ],
          const SizedBox(height: 10),

          // Individual floating rounded chat cards
          Expanded(
            child: threads.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 36,
                            color: c.textSubtle.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No chats yet',
                            style: TextStyle(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap New Chat to start a conversation',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.textSubtle, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.only(bottom: widget.bottomPadding),
                    itemCount: threads.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final thread = threads[index];
                      final lastMsg = vm.lastMessageFor(thread.id);
                      final selected = thread.id == vm.selectedChatId &&
                          MediaQuery.sizeOf(context).width >= 680;
                      const badgeColors = [
                        AppPalette.mint,
                        AppPalette.amber,
                        AppPalette.sky,
                        AppPalette.violet,
                      ];

                      return _FloatingChatCard(
                        thread: thread,
                        lastMessage: lastMsg,
                        preview: _previewFor(lastMsg),
                        timeLabel: lastMsg != null
                            ? _formatTime(lastMsg.timestamp)
                            : '',
                        selected: selected,
                        badgeColor: badgeColors[index % badgeColors.length],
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

class _NewChatButton extends StatelessWidget {
  const _NewChatButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return LiquidBubbleButton(
      onTap: onTap,
      radius: 16,
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      tintStart: c.selectedStart.withValues(alpha: 0.68),
      tintEnd: c.selectedEnd.withValues(alpha: 0.86),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.edit_square, color: Colors.white, size: 14),
          SizedBox(width: 5),
          Text(
            'New Chat',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedFilterPillBar extends StatefulWidget {
  const _SegmentedFilterPillBar({
    required this.activeFolder,
    required this.isMediaActive,
    required this.onSelectFolder,
    required this.onOpenMedia,
  });

  final ChatFolder activeFolder;
  final bool isMediaActive;
  final ValueChanged<ChatFolder> onSelectFolder;
  final VoidCallback onOpenMedia;

  static const _tabs = <(ChatFolder?, String)>[
    (ChatFolder.all, 'All'),
    (ChatFolder.unread, 'Unread'),
    (ChatFolder.groups, 'Groups'),
    (null, 'Media'),
  ];

  @override
  State<_SegmentedFilterPillBar> createState() =>
      _SegmentedFilterPillBarState();
}

class _SegmentedFilterPillBarState extends State<_SegmentedFilterPillBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  int get _activeIndex {
    if (widget.isMediaActive) return _SegmentedFilterPillBar._tabs.length - 1;
    final idx = _SegmentedFilterPillBar._tabs
        .indexWhere((t) => t.$1 == widget.activeFolder);
    return idx == -1 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _fromIndex = _activeIndex.toDouble();
    _toIndex = _fromIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void didUpdateWidget(covariant _SegmentedFilterPillBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _activeIndex.toDouble();
    if (next != _toIndex) {
      // Start smoothly from the current animated position if interrupted
      final t = Curves.easeInOutCubic.transform(_controller.value);
      _fromIndex = _controller.isAnimating
          ? lerpDouble(_fromIndex, _toIndex, t)!
          : _toIndex;
      _toIndex = next;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final tabs = _SegmentedFilterPillBar._tabs;
    final idx = _activeIndex;
    final trackRadius = BorderRadius.circular(999);

    return ClipRRect(
      borderRadius: trackRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 38,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: trackRadius,
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFEDF4F8).withValues(alpha: 0.40),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / tabs.length;
              final pillHeight = constraints.maxHeight;

              return Stack(
                children: [
                  // Liquid gliding droplet pill: stretches elastically mid-slide
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final raw = _controller.value;
                      final curved = Curves.easeOutBack.transform(
                        raw.clamp(0.0, 1.0),
                      );
                      final travel = (_toIndex - _fromIndex).abs();
                      final stretch = _controller.isAnimating
                          ? math.sin(raw * math.pi) *
                              (tabWidth * 0.28 * travel.clamp(0.5, 1.8))
                          : 0.0;
                      // Slight vertical squish while stretching horizontally
                      final squashY = _controller.isAnimating
                          ? math.sin(raw * math.pi) * 2.4
                          : 0.0;

                      final pos = lerpDouble(_fromIndex, _toIndex, curved)!;
                      final centerX = (pos + 0.5) * tabWidth;
                      final width = (tabWidth + stretch).clamp(
                        tabWidth,
                        constraints.maxWidth,
                      );
                      final left = (centerX - width / 2).clamp(
                        0.0,
                        constraints.maxWidth - width,
                      );

                      final pillRadius = BorderRadius.circular(999);
                      return Positioned(
                        left: left,
                        top: squashY * 0.5,
                        width: width,
                        height: pillHeight - squashY,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: pillRadius,
                            boxShadow: [
                              BoxShadow(
                                color: c.isDark
                                    ? Colors.black.withValues(alpha: 0.34)
                                    : const Color(0xFF2B425E)
                                        .withValues(alpha: 0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: pillRadius,
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: pillRadius,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: c.isDark
                                        ? [
                                            Colors.white.withValues(alpha: 0.20),
                                            Colors.white.withValues(alpha: 0.13),
                                          ]
                                        : [
                                            Colors.white.withValues(alpha: 0.78),
                                            Colors.white.withValues(alpha: 0.52),
                                          ],
                                  ),
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: pillRadius,
                                    gradient: RadialGradient(
                                      center: const Alignment(-0.5, -0.9),
                                      radius: 1.25,
                                      colors: [
                                        Colors.white.withValues(
                                          alpha: c.isDark ? 0.14 : 0.28,
                                        ),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final folder = tabs[i].$1;
                              if (folder == null) {
                                widget.onOpenMedia();
                              } else {
                                widget.onSelectFolder(folder);
                              }
                            },
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: i == idx
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: i == idx
                                      ? (c.isDark ? Colors.white : c.textPrimary)
                                      : c.textSubtle,
                                ),
                                child: Text(
                                  tabs[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FloatingChatCard extends StatefulWidget {
  const _FloatingChatCard({
    required this.thread,
    required this.lastMessage,
    required this.preview,
    required this.timeLabel,
    required this.selected,
    required this.badgeColor,
    required this.onTap,
  });

  final ChatThread thread;
  final ChatMessage? lastMessage;
  final String preview;
  final String timeLabel;
  final bool selected;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  State<_FloatingChatCard> createState() => _FloatingChatCardState();
}

class _FloatingChatCardState extends State<_FloatingChatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final selected = widget.selected;
    final thread = widget.thread;
    final titleColor = selected ? c.onSelected : c.textPrimary;
    final subColor =
        selected ? c.onSelected.withValues(alpha: 0.85) : c.textSubtle;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: [
                    c.selectedStart.withValues(alpha: 0.90),
                    c.selectedEnd.withValues(alpha: 0.94),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : LinearGradient(
                  colors: c.isDark
                      ? [
                          (_hovered ? c.hover : c.cardBg).withValues(alpha: 0.56),
                          (_hovered ? c.hover : c.cardBg).withValues(alpha: 0.36),
                        ]
                      : [
                          const Color(0xFFEEF4F8).withValues(alpha: _hovered ? 0.56 : 0.36),
                          const Color(0xFFE1ECF2).withValues(alpha: _hovered ? 0.40 : 0.22),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? null
              : Border.all(
                  color: c.cardBorder,
                  width: 1.0,
                ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? c.selectedEnd.withValues(alpha: 0.28)
                  : c.panelShadow.withValues(alpha: 0.08),
              blurRadius: selected ? 16 : 8,
              offset: Offset(0, selected ? 5 : 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              child: Row(
                children: [
                  UserAvatar(
                    name: thread.title,
                    color: thread.avatarColor,
                    radius: 22,
                    isOnline: thread.isOnline,
                    isGroup: thread.isGroup,
                    onlineBorderColor:
                        selected ? c.selectedStart : Colors.white,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                thread.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.8,
                                  color: titleColor,
                                ),
                              ),
                            ),
                            if (widget.lastMessage?.isOutgoing ?? false) ...[
                              Icon(
                                Icons.done_all_rounded,
                                size: 13.5,
                                color: subColor,
                              ),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              widget.timeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: subColor,
                              ),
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
                                style:
                                    TextStyle(fontSize: 12.2, color: subColor),
                              ),
                            ),
                            if (thread.unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                constraints: const BoxConstraints(minWidth: 22),
                                height: 20,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? Colors.white
                                      : widget.badgeColor.withValues(
                                          alpha: 0.22,
                                        ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${thread.unreadCount}',
                                  style: TextStyle(
                                    color: selected
                                        ? c.selectedEnd
                                        : widget.badgeColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ] else if (thread.isPinned) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.push_pin_outlined,
                                size: 14,
                                color: subColor,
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

class _NewChatDialog extends StatefulWidget {
  const _NewChatDialog({this.onOpenQrScanner});

  final VoidCallback? onOpenQrScanner;

  @override
  State<_NewChatDialog> createState() => _NewChatDialogState();
}

class _NewChatDialogState extends State<_NewChatDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _handleCtrl = TextEditingController();
  bool _isGroup = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'New Chat',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  hintText: _isGroup ? 'Group name' : 'Contact name',
                  filled: true,
                  fillColor: c.inputFill,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _handleCtrl,
                decoration: InputDecoration(
                  hintText: 'username or TC-XXXX-XXXX',
                  filled: true,
                  fillColor: c.inputFill,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (widget.onOpenQrScanner != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onOpenQrScanner?.call();
                    },
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 17),
                    label: const Text('Scan Contact QR Code'),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Group chat'),
                value: _isGroup,
                onChanged: (v) => setState(() => _isGroup = v),
              ),
              const SizedBox(height: 10),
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
                      if (_nameCtrl.text.trim().isEmpty &&
                          _handleCtrl.text.trim().isEmpty) {
                        return;
                      }
                      Navigator.pop(context, (
                        name: _nameCtrl.text.trim(),
                        handle: _handleCtrl.text.trim(),
                        isGroup: _isGroup,
                      ));
                    },
                    child: const Text('Start'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
