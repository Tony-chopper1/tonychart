import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/app_theme.dart';

class StickerGifPicker extends StatefulWidget {
  const StickerGifPicker({
    super.key,
    required this.stickers,
    required this.gifPresets,
    required this.onStickerSelected,
    required this.onGifSelected,
    this.onSearchGifs,
  });

  final List<String> stickers;
  final List<({String tag, Color color})> gifPresets;
  final ValueChanged<String> onStickerSelected;
  final ValueChanged<String> onGifSelected;
  final Future<List<({String tag, Color color})>> Function(String query)?
      onSearchGifs;

  @override
  State<StickerGifPicker> createState() => _StickerGifPickerState();
}

class _StickerGifPickerState extends State<StickerGifPicker>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _gifQuery = '';
  List<({String tag, Color color})>? _remoteGifs;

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

  Future<void> _onGifQueryChanged(String value) async {
    setState(() => _gifQuery = value);
    final fetcher = widget.onSearchGifs;
    if (fetcher == null) return;
    final results = await fetcher(value);
    if (!mounted || _gifQuery != value) return;
    setState(() => _remoteGifs = results);
  }

  @override
  Widget build(BuildContext context) {
    final c = TonyColors.of(context);
    final filteredGifs = _remoteGifs ??
        widget.gifPresets
            .where((g) => g.tag.toLowerCase().contains(_gifQuery.toLowerCase()))
            .toList();

    return Container(
      height: 268,
      decoration: BoxDecoration(
        color: c.sidebar,
        border: Border(top: BorderSide(color: c.hairline)),
      ),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            indicatorColor: c.accent,
            labelColor: c.accent,
            unselectedLabelColor: c.textSubtle,
            dividerColor: c.hairline,
            tabs: const [
              Tab(height: 38, text: 'Stickers'),
              Tab(height: 38, text: 'GIFs'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                GridView.builder(
                  padding: const EdgeInsets.all(10),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 68,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: widget.stickers.length,
                  itemBuilder: (context, index) {
                    final emoji = widget.stickers[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => widget.onStickerSelected(emoji),
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 34)),
                      ),
                    );
                  },
                ),
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: c.inputFill,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: TextField(
                          onChanged: _onGifQueryChanged,
                          style: TextStyle(fontSize: 13.5, color: c.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Search GIFs (privacy-proxied)…',
                            hintStyle:
                                TextStyle(fontSize: 13, color: c.textSubtle),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: c.textSubtle,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(10),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 170,
                          mainAxisExtent: 74,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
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
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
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
