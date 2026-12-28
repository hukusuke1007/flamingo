import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:material_ui/material_ui.dart';

import 'model/user.dart';
import 'pull_to_refresh.dart';
import 'user_tile.dart';

class CollectionPagingListenerPage extends StatefulWidget {
  const CollectionPagingListenerPage({super.key});

  @override
  State<CollectionPagingListenerPage> createState() =>
      _CollectionPagingListenerPageState();
}

class _CollectionPagingListenerPageState
    extends State<CollectionPagingListenerPage> {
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
      ..data.listen(
        (items) {
          if (mounted) {
            setState(() => _items = items);
          }
        },
        // The error of Firestore, such as permission-denied
        onError: (Object error) => print('error: $error'),
      )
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Paging Listener (${_items.length})'),
    ),
    body: PullToRefresh(
      onLoadMore: () async => _collectionPagingListener.loadMore(),
      slivers: [
        SliverList.builder(
          itemCount: _items.length,
          itemBuilder: (context, index) =>
              UserTile(index: index, user: _items[index]),
        ),
      ],
    ),
    floatingActionButton: const AddUserButton(),
  );
}
