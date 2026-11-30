import 'package:flutter/material.dart';

import '../theme/bon_colors.dart';

class SearchablePicker<T> extends StatefulWidget {
  const SearchablePicker({
    super.key,
    required this.title,
    required this.items,
    required this.itemTitle,
    required this.itemSubtitle,
    required this.searchTextOf,
    this.itemTrailing,
    this.filterTagOf,
    this.filterTags = const <String>[],
    this.searchHint = 'Cari nama atau kata kunci...',
    this.emptyText = 'Data tidak ditemukan.',
    this.addButtonLabel,
    this.onAddNew,
  });

  final String title;
  final List<T> items;
  final String Function(T item) itemTitle;
  final String Function(T item) itemSubtitle;
  final String Function(T item) searchTextOf;
  final Widget? Function(T item)? itemTrailing;
  final String Function(T item)? filterTagOf;
  final List<String> filterTags;
  final String searchHint;
  final String emptyText;
  final String? addButtonLabel;
  final Future<T?> Function(BuildContext sheetContext)? onAddNew;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) itemTitle,
    required String Function(T item) itemSubtitle,
    required String Function(T item) searchTextOf,
    Widget? Function(T item)? itemTrailing,
    String Function(T item)? filterTagOf,
    List<String> filterTags = const <String>[],
    String searchHint = 'Cari nama atau kata kunci...',
    String emptyText = 'Data tidak ditemukan.',
    String? addButtonLabel,
    Future<T?> Function(BuildContext sheetContext)? onAddNew,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SearchablePicker<T>(
        title: title,
        items: items,
        itemTitle: itemTitle,
        itemSubtitle: itemSubtitle,
        searchTextOf: searchTextOf,
        itemTrailing: itemTrailing,
        filterTagOf: filterTagOf,
        filterTags: filterTags,
        searchHint: searchHint,
        emptyText: emptyText,
        addButtonLabel: addButtonLabel,
        onAddNew: onAddNew,
      ),
    );
  }

  @override
  State<SearchablePicker<T>> createState() => _SearchablePickerState<T>();
}

class _SearchablePickerState<T> extends State<SearchablePicker<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String? _selectedTag;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<T> get _filtered {
    final q = _query.trim().toLowerCase();
    return widget.items.where((item) {
      if (_selectedTag != null && widget.filterTagOf != null) {
        if (widget.filterTagOf!(item) != _selectedTag) return false;
      }
      if (q.isEmpty) return true;
      return widget.searchTextOf(item).toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final border = BonColors.borderOf(context);
    final list = _filtered;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (widget.onAddNew != null &&
                        widget.addButtonLabel != null)
                      TextButton.icon(
                        onPressed: () async {
                          final created = await widget.onAddNew!(context);
                          if (created != null && context.mounted) {
                            Navigator.pop<T>(context, created);
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(widget.addButtonLabel!),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    isDense: true,
                  ),
                ),
              ),
              if (widget.filterTags.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: const Text('Semua'),
                          selected: _selectedTag == null,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) =>
                              setState(() => _selectedTag = null),
                        ),
                      ),
                      ...widget.filterTags.map((tag) {
                        final selected = tag == _selectedTag;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(tag),
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              setState(
                                () => _selectedTag = selected ? null : tag,
                              );
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Divider(height: 1, color: border),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            widget.emptyText,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: textSecondary),
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: border),
                        itemBuilder: (context, index) {
                          final item = list[index];
                          final subtitle = widget.itemSubtitle(item);
                          return ListTile(
                            title: Text(
                              widget.itemTitle(item),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: subtitle.isEmpty
                                ? null
                                : Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                            trailing: widget.itemTrailing?.call(item),
                            onTap: () => Navigator.pop<T>(context, item),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
