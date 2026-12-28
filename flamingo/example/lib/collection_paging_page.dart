import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';

import 'model/user.dart';
import 'widgets.dart';

class CollectionPagingPage extends StatefulWidget {
  const CollectionPagingPage({super.key});

  @override
  State<CollectionPagingPage> createState() => _CollectionPagingPageState();
}

class _CollectionPagingPageState extends State<CollectionPagingPage> {
  final _refreshController = RefreshController();

  // To use a collection group, set
  // `firestoreInstance.collectionGroup('user').orderBy('updatedAt')` to query.
  final _collectionPaging = CollectionPaging<User>(
    query: User().collectionRef.orderBy('updatedAt', descending: true),
    limit: 20,
    decode: (snap) => User(snapshot: snap),
  );

  List<User> _items = [];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // 1. Load from cache
    // 2. Load from serverAndCache
    _setItems(await _collectionPaging.load(fromCache: _setItems));
  }

  void _setItems(List<User> items) {
    if (mounted) {
      setState(() => _items = items);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Paging (${_items.length})'),
    ),
    body: PagingView(
      controller: _refreshController,
      onRefresh: () async {
        _setItems(await _collectionPaging.load());
        _refreshController.refreshCompleted();
      },
      onLoading: () async {
        _setItems([..._items, ...await _collectionPaging.loadMore()]);
        _refreshController.loadComplete();
      },
      child: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final user = _items[index];
          return ListTile(
            title: Text(user.id, maxLines: 1),
            subtitle: Text(
              '${index + 1} ${user.name} ${user.updatedAt?.toDate()}',
              maxLines: 1,
            ),
          );
        },
      ),
    ),
  );
}
