import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';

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

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (metrics.maxScrollExtent > 0 && metrics.extentAfter == 0) {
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
      NotificationListener<ScrollUpdateNotification>(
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
