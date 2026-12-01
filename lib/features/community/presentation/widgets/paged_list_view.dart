import 'package:flutter/material.dart';

/// Client-side paged list: renders [pageSize] items at a time and
/// automatically reveals the next page when the user scrolls near the end,
/// with a small loader as the last row. Pull-to-refresh hosts reset the
/// page by bumping [resetKey].
class PagedListView extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.pageSize = 20,
    this.separatorBuilder,
    this.padding,
    this.physics,
    this.controller,
    this.resetKey = 0,
    this.keyboardDismissBehavior,
  });

  /// Total number of items currently matching the filters.
  final int itemCount;
  final int pageSize;

  /// Builds the row for a real item index (< itemCount).
  final IndexedWidgetBuilder itemBuilder;

  /// Optional separator between rows (same contract as ListView.separated:
  /// called with the index of the item the separator follows).
  final IndexedWidgetBuilder? separatorBuilder;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final ScrollController? controller;

  /// Change this value (e.g. increment on pull-to-refresh) to reset to
  /// page 1.
  final int resetKey;
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  @override
  State<PagedListView> createState() => _PagedListViewState();
}

class _PagedListViewState extends State<PagedListView> {
  static const double _loadMoreThreshold = 240;

  int _visible = 0;
  ScrollController? _ownedController;
  ScrollController? _attachedController;

  ScrollController get _scrollController =>
      widget.controller ?? (_ownedController ??= ScrollController());

  void _attach() {
    _attachedController = _scrollController;
    _attachedController!.addListener(_onScroll);
  }

  @override
  void initState() {
    super.initState();
    _visible = widget.pageSize;
    _attach();
  }

  @override
  void didUpdateWidget(PagedListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Controller swapped (e.g. parent recreated it): the listener used
    // to stay glued to the OLD controller — load-more silently died.
    if (!identical(widget.controller, oldWidget.controller)) {
      _attachedController?.removeListener(_onScroll);
      _attach();
    }
    if (widget.resetKey != oldWidget.resetKey ||
        widget.itemCount < oldWidget.itemCount) {
      // Shrink or explicit refresh restarts paging at page 1. Growth
      // alone must NOT reset — live streams re-emit constantly and a
      // reset on every emission yanked the user's scroll position.
      _visible = widget.pageSize;
    } else if (widget.itemCount > _visible &&
        _visible < widget.pageSize) {
      // Recover from a shrink-clamp once the list grows back —
      // otherwise fewer than pageSize rows show with no way to load more.
      _visible = widget.pageSize > widget.itemCount
          ? widget.itemCount
          : widget.pageSize;
    }
    if (widget.itemCount < _visible) {
      _visible = widget.itemCount;
    }
  }

  @override
  void dispose() {
    _attachedController?.removeListener(_onScroll);
    _ownedController?.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final ScrollPosition pos = _scrollController.position;
    if (pos.pixels > pos.maxScrollExtent - _loadMoreThreshold &&
        _visible < widget.itemCount) {
      setState(() =>
          _visible = (_visible + widget.pageSize).clamp(0, widget.itemCount));
    }
  }

  @override
  Widget build(BuildContext context) {
    final int real = _visible.clamp(0, widget.itemCount);
    final bool hasMore = real < widget.itemCount;
    final IndexedWidgetBuilder? sep = widget.separatorBuilder;

    // Without separators: real rows + optional trailing loader.
    // With separators: real*2-1 interleaved slots, loader appended last.
    final int total = sep == null
        ? real + (hasMore ? 1 : 0)
        : (real == 0 ? 0 : real * 2 - 1 + (hasMore ? 1 : 0));

    return ListView.builder(
      controller: _scrollController,
      padding: widget.padding,
      physics: widget.physics,
      keyboardDismissBehavior: widget.keyboardDismissBehavior,
      itemCount: total,
      itemBuilder: (BuildContext context, int index) {
        if (hasMore && index == total - 1) return _loader();
        if (sep == null) return widget.itemBuilder(context, index);
        if (index.isOdd) {
          return sep(context, index ~/ 2);
        }
        return widget.itemBuilder(context, index ~/ 2);
      },
    );
  }

  Widget _loader() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
