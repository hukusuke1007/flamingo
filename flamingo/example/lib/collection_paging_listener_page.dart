import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';

import 'model/user.dart';
import 'user_tile.dart';
import 'widgets.dart';

class CollectionPagingListenerPage extends StatefulWidget {
  const CollectionPagingListenerPage({super.key});

  @override
  State<CollectionPagingListenerPage> createState() =>
      _CollectionPagingListenerPageState();
}

class _CollectionPagingListenerPageState
    extends State<CollectionPagingListenerPage> {
  final _refreshController = RefreshController();
  final _collectionPagingListener = CollectionPagingListener<User>(
    query: User().collectionRef.orderBy('updatedAt', descending: true),
    initialLimit: 20,
    pagingLimit: 20,
    decode: (snap) => User(snapshot: snap),
  );

  List<User> _items = [];

  @override
  void initState() {
    super.initState();
    _collectionPagingListener
      ..fetch()
      ..data.listen((items) {
        if (mounted) {
          setState(() => _items = items);
        }
      })
      ..docChanges.listen((changes) {
        for (final DocumentChangeData(:doc, :docChange) in changes) {
          print(
            'id: ${doc.id}, changeType: ${docChange.type}, '
            'oldIndex: ${docChange.oldIndex}, newIndex: ${docChange.newIndex}, '
            'cache: ${docChange.doc.metadata.isFromCache}',
          );
        }
      });
  }

  @override
  void dispose() {
    unawaited(_collectionPagingListener.dispose());
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Paging Listener (${_items.length})'),
    ),
    body: PagingView(
      controller: _refreshController,
      onRefresh: _refreshController.refreshCompleted,
      onLoading: () {
        _collectionPagingListener.loadMore();
        _refreshController.loadComplete();
      },
      child: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (context, index) =>
            UserTile(index: index, user: _items[index]),
      ),
    ),
    floatingActionButton: const AddUserButton(),
  );
}
