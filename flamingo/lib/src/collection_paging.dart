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

  /// Incremented by [load], so [loadMore] which was called before it does not
  /// change the position.
  int _loadCount = 0;

  /// [loadMore] waits for this to start from the correct position.
  Future<void> _lastRequest = Future.value();

  /// Loads the first page.
  Future<List<T>> load({
    Source source = Source.serverAndCache,
    void Function(List<T>)? fromCache,
  }) => _request(_loadFirst(++_loadCount, source, fromCache));

  /// Loads the next page. It waits if the previous page is loading.
  Future<List<T>> loadMore({
    Source source = Source.serverAndCache,
  }) {
    final loadCount = _loadCount;
    return _request(_lastRequest.then((_) => _loadNext(loadCount, source)));
  }

  Future<List<T>> _request(Future<List<T>> request) {
    _lastRequest = request.then<void>((_) {}, onError: (Object _) {});
    return request;
  }

  Future<List<T>> _loadFirst(
    int loadCount,
    Source source,
    void Function(List<T>)? fromCache,
  ) async {
    Future<List<T>> load(Source source) async {
      final documents = await _load(source);
      if (loadCount == _loadCount) {
        _startAfterDocument = documents.lastOrNull;
      }
      return documents.map(decode).toList();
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
    final documents = await _load(
      source,
      startAfterDocument: _startAfterDocument,
    );
    if (loadCount == _loadCount && documents.isNotEmpty) {
      _startAfterDocument = documents.last;
    }
    return documents.map(decode).toList();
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
