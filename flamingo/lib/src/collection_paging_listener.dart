import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:rxdart/rxdart.dart';

/// The change of a document.
class DocumentChangeData<T extends Document<T>> {
  DocumentChangeData({
    required this.doc,
    required this.docChange,
  });

  /// The document after the change. It is the last one if it was removed.
  final T doc;

  /// The change which was notified by Firestore.
  final DocumentChange docChange;
}

/// CollectionPagingListener is SnapshotListener + Paging features.
class CollectionPagingListener<T extends Document<T>> {
  /// Creates the instance. All documents are listened to if [initialLimit] is
  /// null.
  CollectionPagingListener({
    required this.query,
    this.initialLimit,
    this.pagingLimit,
    required this.decode,
  }) : _limit = initialLimit;

  /// The query to be listened to.
  final Query<Map<String, dynamic>> query;

  /// The number of the documents in the first page.
  final int? initialLimit;

  /// The number of the documents to be added by [loadMore].
  final int? pagingLimit;

  /// Converts the snapshot to the document.
  final T Function(DocumentSnapshot<Map<String, dynamic>>) decode;

  /// The documents of all the loaded pages.
  ///
  /// The errors of Firestore, such as `permission-denied`, and [decode] are also
  /// added.
  ValueStream<List<T>> get data => _dataController.stream;

  /// The changes from the previous [data].
  ///
  /// Firestore is listened to again by [loadMore], so the documents which are
  /// already loaded are also added as [DocumentChangeType.added]. The changes
  /// are not added if [decode] fails.
  Stream<List<DocumentChangeData<T>>> get docChanges =>
      _docChangesController.stream;

  /// The number of the documents in [data].
  int get count => _count;

  /// Whether the next page can exist.
  bool get hasMore => _hasMore;

  final BehaviorSubject<List<T>> _dataController =
      BehaviorSubject<List<T>>.seeded([]);
  final PublishSubject<List<DocumentChangeData<T>>> _docChangesController =
      PublishSubject<List<DocumentChangeData<T>>>();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _disposer;

  int _count = 0;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isDisposed = false;
  int? _limit;

  /// To dispose SnapshotListener.
  Future<void> dispose() async {
    _isDisposed = true;
    await _disposer?.cancel();
    await _dataController.close();
    await _docChangesController.close();
  }

  /// Listen to snapshot from SnapshotListener.
  void fetch() {
    assert(_disposer == null, 'fetch() can be called only once.');
    _listen();
  }

  /// To load next page data using SnapshotListener.
  ///
  /// This is ignored while the previous page is loading.
  void loadMore() {
    if (_disposer != null &&
        !_isLoading &&
        _hasMore &&
        _limit != null &&
        pagingLimit != null) {
      _limit = _limit! + pagingLimit!;
      _listen();
    }
  }

  void _listen() {
    if (_isDisposed) {
      return;
    }
    _isLoading = true;
    unawaited(_disposer?.cancel());
    final limit = _limit;
    // The changes are applied to this. It is null if [decode] failed, because
    // the next changes can't be applied to the incomplete list.
    List<T>? docs = [];

    void onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
      final previous = docs;
      docs = null;
      final changes = [
        for (final change in snapshot.docChanges)
          DocumentChangeData(doc: decode(change.doc), docChange: change),
      ];
      final current = previous != null
          ? _applyChanges(previous, changes)
          : snapshot.docs.map(decode).toList();
      docs = current;
      _count = current.length;
      _hasMore = limit != null && current.length >= limit;
      // Not to change the list which is already used by the UI.
      _dataController.add([...current]);
      if (changes.isNotEmpty) {
        _docChangesController.add(changes);
      }
    }

    void onError(Object error, StackTrace stackTrace) {
      _isLoading = false;
      _dataController.addError(error, stackTrace);
    }

    _disposer = (limit != null ? query.limit(limit) : query).snapshots().listen(
      (snapshot) {
        _isLoading = false;
        try {
          onSnapshot(snapshot);
        } on Object catch (error, stackTrace) {
          onError(error, stackTrace);
        }
      },
      onError: onError,
    );
  }

  List<T> _applyChanges(List<T> docs, List<DocumentChangeData<T>> changes) {
    for (final DocumentChangeData(:doc, docChange: change) in changes) {
      switch (change.type) {
        case DocumentChangeType.added:
          docs.insert(change.newIndex, doc);
        case DocumentChangeType.modified:
          docs
            ..removeAt(change.oldIndex)
            ..insert(change.newIndex, doc);
        case DocumentChangeType.removed:
          docs.removeAt(change.oldIndex);
      }
    }
    return docs;
  }
}
