import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'model/document.dart';

/// Loads the documents of the query page by page.
class CollectionPaging<T extends Document<T>> {
  /// Creates the instance. All documents are loaded if [limit] is null.
  CollectionPaging({
    required this.query,
    this.limit,
    required this.decode,
  });

  /// The query to be loaded.
  final Query<Map<String, dynamic>> query;

  /// The number of the documents in a page.
  final int? limit;

  /// Converts the snapshot to the document.
  final T Function(DocumentSnapshot<Map<String, dynamic>>) decode;
  DocumentSnapshot<Map<String, dynamic>>? _startAfterDocument;

  /// Incremented by [load], to ignore [loadMore] which was called before it.
  int _loadCount = 0;

  /// [loadMore] waits for this to start from the correct position.
  Future<void> _lastRequest = Future.value();

  /// Loads the first page.
  Future<List<T>> load({
    Source source = Source.serverAndCache,
    void Function(List<T>)? fromCache,
  }) => _request(_loadFirst(++_loadCount, source, fromCache));

  /// Loads the next page. It waits if the previous page is loading.
  ///
  /// Returns the empty list if there are no more documents, or if [load] is
  /// called before this is completed, because the first page is shown again.
  Future<List<T>> loadMore({
    Source source = Source.serverAndCache,
  }) {
    final loadCount = _loadCount;
    return _request(_lastRequest.then((_) => _loadNext(loadCount, source)));
  }

  Future<List<T>> _request(Future<List<T>> request) {
    final completer = Completer<void>();
    _lastRequest = completer.future;
    return request.whenComplete(completer.complete);
  }

  Future<List<T>> _loadFirst(
    int loadCount,
    Source source,
    void Function(List<T>)? fromCache,
  ) async {
    Future<List<T>> load(Source source) async {
      final snapshots = await _load(source);
      final documents = snapshots.map(decode).toList();
      if (loadCount == _loadCount) {
        _startAfterDocument = snapshots.lastOrNull;
      }
      return documents;
    }

    if (fromCache != null) {
      List<T> cache;
      try {
        cache = await load(Source.cache);
      } on Exception catch (_) {
        cache = [];
      }
      fromCache(cache);
    }
    return await load(source);
  }

  Future<List<T>> _loadNext(int loadCount, Source source) async {
    if (loadCount != _loadCount) {
      return [];
    }
    final List<DocumentSnapshot<Map<String, dynamic>>> snapshots;
    try {
      snapshots = await _load(
        source,
        startAfterDocument: _startAfterDocument,
      );
    } on Object {
      if (loadCount != _loadCount) {
        return [];
      }
      rethrow;
    }
    if (loadCount != _loadCount) {
      return [];
    }
    // The position is not changed if [decode] fails, not to skip the page.
    final documents = snapshots.map(decode).toList();
    if (snapshots.isNotEmpty) {
      _startAfterDocument = snapshots.last;
    }
    return documents;
  }

  Future<List<DocumentSnapshot<Map<String, dynamic>>>> _load(
    Source source, {
    DocumentSnapshot? startAfterDocument,
  }) async {
    var dataSource = query;
    if (limit != null) {
      dataSource = dataSource.limit(limit!);
    }
    if (startAfterDocument != null) {
      dataSource = dataSource.startAfterDocument(startAfterDocument);
    }
    final result = await dataSource.get(GetOptions(source: source));
    return result.docs;
  }
}
