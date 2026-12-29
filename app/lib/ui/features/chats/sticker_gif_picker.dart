import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

class StickerGifPicker extends StatefulWidget {
  const StickerGifPicker({
    super.key,
    required this.stickers,
    required this.gifPresets,
    required this.onStickerSelected,
    required this.onGifSelected,
  });

  final List<String> stickers;
  final List<({String tag, Color color})> gifPresets;
  final ValueChanged<String> onStickerSelected;
  final ValueChanged<String> onGifSelected;

  @override
  State<StickerGifPicker> createState() => _StickerGifPickerState();
}

class _StickerGifPickerState extends State<StickerGifPicker>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _gifQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredGifs = widget.gifPresets
        .where((g) => g.tag.toLowerCase().contains(_gifQuery.toLowerCase()))
        .toList();

    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Stickers'),
              Tab(text: 'GIFs (Proxied)'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 74,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: widget.stickers.length,
                  itemBuilder: (context, index) {
                    final emoji = widget.stickers[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => widget.onStickerSelected(emoji),
                      child: Container(
                        decoration: BoxDecoration(
                          color: ChatBubbleColors.of(context).surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(emoji, style: const TextStyle(fontSize: 32)),
                      ),
                    );
                  },
                ),
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: TextField(
                        onChanged: (v) => setState(() => _gifQuery = v),
                        decoration: const InputDecoration(
                          hintText: 'Search GIFs via Rust privacy proxy…',
                          prefixIcon: Icon(Icons.gif_box_outlined, size: 20),
                          isDense: true,
                        ),
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 180,
                          mainAxisExtent: 76,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: filteredGifs.length,
                        itemBuilder: (context, index) {
                          final preset = filteredGifs[index];
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => widget.onGifSelected(preset.tag),
                            child: Container(
                              decoration: BoxDecoration(
                                color: preset.color,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                preset.tag.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
