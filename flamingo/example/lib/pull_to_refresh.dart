import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';

/// Pull to refresh and infinite loading for [slivers].
class PullToRefresh extends StatefulWidget {
  const PullToRefresh({
    required this.slivers,
    this.onRefresh,
    this.onLoadMore,
    super.key,
  });

  final List<Widget> slivers;

  /// Called when the list is pulled down. It can't be pulled if this is null.
  final Future<void> Function()? onRefresh;

  /// Called when the list is scrolled to the end.
  final Future<void> Function()? onLoadMore;

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh> {
  bool _isLoadingMore = false;

  /// Whether [_loadMore] was already called for the current scroll. The end is
  /// notified repeatedly while the list bounces.
  bool _isEndNotified = false;

  bool _onScroll(ScrollNotification notification) {
    // The scroll of a list in the slivers, such as a horizontal one.
    if (notification.depth != 0) {
      return false;
    }
    final metrics = notification.metrics;
    if (notification is UserScrollNotification) {
      // It is notified only when the user starts to scroll.
      if (notification.direction == ScrollDirection.reverse) {
        _isEndNotified = false;
      }
    } else if (notification is ScrollUpdateNotification &&
        !_isEndNotified &&
        metrics.extentAfter == 0 &&
        // The list which does not fill the screen can also be scrolled.
        (metrics.maxScrollExtent > 0 || metrics.outOfRange)) {
      _isEndNotified = true;
      // The state can't be changed while handling the notification.
      unawaited(Future(_loadMore));
    }
    return false;
  }

  Future<void> _loadMore() async {
    final onLoadMore = widget.onLoadMore;
    if (onLoadMore == null || _isLoadingMore || !mounted) {
      return;
    }
    setState(() => _isLoadingMore = true);
    try {
      await onLoadMore();
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            if (widget.onRefresh case final onRefresh?)
              CupertinoSliverRefreshControl(onRefresh: onRefresh),
            ...widget.slivers,
            if (_isLoadingMore)
              const SliverPadding(
                padding: EdgeInsets.symmetric(vertical: 16),
                sliver: SliverToBoxAdapter(child: CupertinoActivityIndicator()),
              ),
          ],
        ),
      );
}
