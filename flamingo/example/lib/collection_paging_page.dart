import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:material_ui/material_ui.dart';

import 'model/user.dart';
import 'pull_to_refresh.dart';

class CollectionPagingPage extends StatefulWidget {
  const CollectionPagingPage({super.key});

  @override
  State<CollectionPagingPage> createState() => _CollectionPagingPageState();
}

class _CollectionPagingPageState extends State<CollectionPagingPage> {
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
    body: PullToRefresh(
      onRefresh: () async => _setItems(await _collectionPaging.load()),
      onLoadMore: () async {
        final items = await _collectionPaging.loadMore();
        _setItems([..._items, ...items]);
      },
      slivers: [
        SliverList.builder(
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
      ],
    ),
  );
}
