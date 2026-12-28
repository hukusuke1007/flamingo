import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';

import 'model/user.dart';
import 'user_tile.dart';
import 'widgets.dart';

class CollectionPagingListenerStreamBuilderPage extends StatefulWidget {
  const CollectionPagingListenerStreamBuilderPage({super.key});

  @override
  State<CollectionPagingListenerStreamBuilderPage> createState() =>
      _CollectionPagingListenerStreamBuilderPageState();
}

class _CollectionPagingListenerStreamBuilderPageState
    extends State<CollectionPagingListenerStreamBuilderPage> {
  final _refreshController = RefreshController();
  final _collectionPagingListener = CollectionPagingListener<User>(
    query: User().collectionRef.orderBy('updatedAt', descending: true),
    initialLimit: 20,
    pagingLimit: 20,
    decode: (snap) => User(snapshot: snap),
  );

  @override
  void initState() {
    super.initState();
    _collectionPagingListener.fetch();
  }

  @override
  void dispose() {
    unawaited(_collectionPagingListener.dispose());
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<User>>(
    stream: _collectionPagingListener.data,
    initialData: const [],
    builder: (context, snapshot) {
      final items = snapshot.requireData;
      return Scaffold(
        appBar: AppBar(
          title: Text('StreamBuilder (${items.length})'),
        ),
        body: PagingView(
          controller: _refreshController,
          onRefresh: _refreshController.refreshCompleted,
          onLoading: () {
            _collectionPagingListener.loadMore();
            _refreshController.loadComplete();
          },
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) =>
                UserTile(index: index, user: items[index]),
          ),
        ),
        floatingActionButton: const AddUserButton(),
      );
    },
  );
}
