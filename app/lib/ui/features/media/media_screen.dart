import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tonychart/domain/models/models.dart';
import 'package:tonychart/ui/core/app_theme.dart';
import 'package:tonychart/ui/core/app_view_model.dart';
import 'package:tonychart/ui/core/glass_surface.dart';

/// Shared media library organized into Images, MP4, MP3, and Links.
class MediaScreen extends StatefulWidget {
  const MediaScreen({
    super.key,
    required this.viewModel,
    this.onBack,
  });

  final AppViewModel viewModel;
  final VoidCallback? onBack;

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  MediaCategory _category = MediaCategory.images;
  String? _playingId;

  static const _tabs = [
    (MediaCategory.images, 'Images', Icons.image_outlined),
    (MediaCategory.mp4, 'MP4', Icons.videocam_outlined),
    (MediaCategory.mp3, 'MP3', Icons.audiotrack_outlined),
    (MediaCategory.links, 'Links', Icons.link_rounded),
  ];

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return DateFormat('HH:mm').format(dt);
    }
    return DateFormat('MMM d').format(dt);
  }

  void _copyLink(String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copied'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _openPreview(MediaItem item) {
    if (item.category == MediaCategory.links && item.url != null) {
      _copyLink(item.url!);
      return;
    }
    final c = TonyColors.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: item.accentColor.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        switch (item.category) {
                          MediaCategory.images => Icons.image_rounded,
                          MediaCategory.mp4 => Icons.play_circle_fill_rounded,
                          MediaCategory.mp3 => Icons.audiotrack_rounded,
                          MediaCategory.links => Icons.link_rounded,
                        },
                        color: item.accentColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            '${item.meta} · ${item.chatTitle}',
                            style: TextStyle(fontSize: 12, color: c.textSubtle),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 150,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        item.accentColor.withValues(alpha: 0.45),
                        item.accentColor.withValues(alpha: 0.14),
                      ],
                    ),
                  ),
                  child: item.imageBytes != null
                      ? Image.memory(item.imageBytes!, fit: BoxFit.cover)
                      : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        switch (item.category) {
                          MediaCategory.images => Icons.photo_outlined,
                          MediaCategory.mp4 => Icons.play_arrow_rounded,
                          MediaCategory.mp3 => Icons.graphic_eq_rounded,
                          MediaCategory.links => Icons.open_in_new_rounded,
                        },
                        size: 46,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      if (item.duration != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.duration!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Shared by ${item.senderName} · ${_formatDate(item.timestamp)}',
                  style: TextStyle(fontSize: 12, color: c.textSubtle),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final items = widget.viewModel.mediaItemsFor(_category);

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
        title: const Text('Media'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: c.hairline),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: _MediaLiquidPillBar(
              tabs: _tabs,
              selected: _category,
              onSelect: (cat) => setState(() => _category = cat),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'No items yet',
                      style: TextStyle(color: c.textSubtle, fontSize: 13.5),
                    ),
                  )
                : switch (_category) {
                    MediaCategory.images => _ImagesGrid(
                        items: items,
                        onTap: _openPreview,
                      ),
                    MediaCategory.mp4 => _Mp4Grid(
                        items: items,
                        onTap: _openPreview,
                      ),
                    MediaCategory.mp3 => _Mp3List(
                        items: items,
                        playingId: _playingId,
                        formatDate: _formatDate,
                        onTogglePlay: (id) => setState(
                          () => _playingId = _playingId == id ? null : id,
                        ),
                      ),
                    MediaCategory.links => _LinksList(
                        items: items,
                        formatDate: _formatDate,
                        onCopy: _copyLink,
                      ),
                  },
          ),
        ],
      ),
    );
  }
}

class _MediaLiquidPillBar extends StatefulWidget {
  const _MediaLiquidPillBar({
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<(MediaCategory, String, IconData)> tabs;
  final MediaCategory selected;
  final ValueChanged<MediaCategory> onSelect;

  @override
  State<_MediaLiquidPillBar> createState() => _MediaLiquidPillBarState();
}

class _MediaLiquidPillBarState extends State<_MediaLiquidPillBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  int get _activeIndex {
    final idx = widget.tabs.indexWhere((t) => t.$1 == widget.selected);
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
  void didUpdateWidget(covariant _MediaLiquidPillBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _activeIndex.toDouble();
    if (next != _toIndex) {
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
    final tabs = widget.tabs;
    final idx = _activeIndex;
    final trackRadius = BorderRadius.circular(999);

    return ClipRRect(
      borderRadius: trackRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 40,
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
                            onTap: () => widget.onSelect(tabs[i].$1),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tabs[i].$3,
                                    size: 15,
                                    color: i == idx
                                        ? (c.isDark
                                            ? Colors.white
                                            : c.textPrimary)
                                        : c.textSubtle,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: AnimatedDefaultTextStyle(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: i == idx
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: i == idx
                                            ? (c.isDark
                                                ? Colors.white
                                                : c.textPrimary)
                                            : c.textSubtle,
                                      ),
                                      child: Text(
                                        tabs[i].$2,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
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

class _ImagesGrid extends StatelessWidget {
  const _ImagesGrid({required this.items, required this.onTap});

  final List<MediaItem> items;
  final ValueChanged<MediaItem> onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.96,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return GestureDetector(
          onTap: () => onTap(item),
          child: GlassPanel(
            radius: 18,
            blurSigma: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          item.accentColor.withValues(alpha: c.isDark ? 0.42 : 0.50),
                          item.accentColor.withValues(alpha: c.isDark ? 0.14 : 0.22),
                        ],
                      ),
                    ),
                    child: item.imageBytes != null
                        ? Image.memory(
                            item.imageBytes!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          )
                        : Center(
                            child: Icon(
                              Icons.photo_outlined,
                              size: 36,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.meta} · ${item.chatTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: c.textSubtle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Mp4Grid extends StatelessWidget {
  const _Mp4Grid({required this.items, required this.onTap});

  final List<MediaItem> items;
  final ValueChanged<MediaItem> onTap;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 280,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.28,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return GestureDetector(
          onTap: () => onTap(item),
          child: GlassPanel(
            radius: 18,
            blurSigma: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              item.accentColor.withValues(alpha: c.isDark ? 0.44 : 0.54),
                              item.accentColor.withValues(alpha: c.isDark ? 0.14 : 0.22),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.34),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      if (item.duration != null)
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.duration!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.meta} · ${item.chatTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: c.textSubtle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Mp3List extends StatelessWidget {
  const _Mp3List({
    required this.items,
    required this.playingId,
    required this.formatDate,
    required this.onTogglePlay,
  });

  final List<MediaItem> items;
  final String? playingId;
  final String Function(DateTime) formatDate;
  final ValueChanged<String> onTogglePlay;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final isPlaying = playingId == item.id;
        return GlassPanel(
          radius: 18,
          blurSigma: 14,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => onTogglePlay(item.id),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: item.accentColor.withValues(alpha: 0.24),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: item.accentColor,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.senderName} · ${item.meta}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: c.textSubtle),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.duration ?? '0:00',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isPlaying ? item.accentColor : c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatDate(item.timestamp),
                    style: TextStyle(fontSize: 11, color: c.textSubtle),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LinksList extends StatelessWidget {
  const _LinksList({
    required this.items,
    required this.formatDate,
    required this.onCopy,
  });

  final List<MediaItem> items;
  final String Function(DateTime) formatDate;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final url = item.url ?? '';
        return GlassPanel(
          radius: 18,
          blurSigma: 14,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.accentColor.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.link_rounded,
                  color: item.accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.accent),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.chatTitle} · ${formatDate(item.timestamp)}',
                      style: TextStyle(fontSize: 11, color: c.textSubtle),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy link',
                onPressed: () => onCopy(url),
                icon: Icon(Icons.copy_rounded, size: 18, color: c.textSubtle),
              ),
            ],
          ),
        );
      },
    );
  }
}
