// The fakes return only what the tests need.
// ignore_for_file: subtype_of_sealed_class, avoid_implementing_value_types

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Json = Map<String, dynamic>;

/// Uses the fakes instead of Firebase.
FakeFirestore setUpFakes() {
  final firestore = FakeFirestore();
  Flamingo.overrideWithSetting(
    firestoreInstance: firestore,
    storageInstance: FakeStorage(),
    isWebCache: false,
  );
  return firestore;
}

class FakeApp extends Fake implements FirebaseApp {
  @override
  String get name => '[DEFAULT]';
}

class FakeFirestore extends Fake implements FirebaseFirestore {
  FakeFirestore({this.databaseId = '(default)'});

  @override
  String databaseId;

  @override
  FirebaseApp app = FakeApp();

  @override
  Settings settings = const Settings();

  final List<FakeWriteBatch> batches = [];

  @override
  WriteBatch batch() {
    final batch = FakeWriteBatch();
    batches.add(batch);
    return batch;
  }

  @override
  DocumentReference<Json> doc(String documentPath) =>
      FakeDocumentReference(documentPath, this);

  @override
  CollectionReference<Json> collection(String collectionPath) =>
      FakeCollectionReference(collectionPath, this);
}

class FakeWriteBatch extends Fake implements WriteBatch {
  /// The lists of the path and the data.
  final List<List<Object?>> writes = [];
  Error? error;
  bool isCommitted = false;

  /// [commit] waits for this.
  Future<void>? completion;

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) =>
      writes.add([document.path, data]);

  @override
  void update<T>(DocumentReference<T> document, T data) =>
      writes.add([document.path, data]);

  @override
  void delete(DocumentReference document) => writes.add([document.path, null]);

  @override
  Future<void> commit() async {
    isCommitted = true;
    await Future<void>.value();
    await completion;
    if (error case final error?) {
      throw error;
    }
  }
}

class FakeDocumentReference extends Fake implements DocumentReference<Json> {
  FakeDocumentReference(String path, [this._firestore])
    : path = path.replaceAll(RegExp('^/'), '');

  final FirebaseFirestore? _firestore;

  @override
  FirebaseFirestore get firestore => _firestore ?? firestoreInstance;

  @override
  final String path;

  @override
  String get id => path.split('/').last;

  @override
  CollectionReference<Json> get parent => FakeCollectionReference(
    path.substring(0, path.lastIndexOf('/')),
    firestore,
  );

  @override
  CollectionReference<Json> collection(String collectionPath) =>
      FakeCollectionReference(
        path.isEmpty ? collectionPath : '$path/$collectionPath',
        firestore,
      );
}

class FakeCollectionReference extends Fake
    implements CollectionReference<Json> {
  FakeCollectionReference(this.path, [this._firestore]);

  static int _count = 0;

  final FirebaseFirestore? _firestore;

  @override
  FirebaseFirestore get firestore => _firestore ?? firestoreInstance;

  @override
  final String path;

  @override
  DocumentReference<Json> doc([String? path]) => FakeDocumentReference(
    '${this.path}/${path ?? 'auto${_count++}'}',
    firestore,
  );
}

class FakeDocumentSnapshot extends Fake implements QueryDocumentSnapshot<Json> {
  FakeDocumentSnapshot(String path, this._data)
    : reference = FakeDocumentReference(path);

  final Json _data;
  int dataCount = 0;

  @override
  final DocumentReference<Json> reference;

  @override
  String get id => reference.id;

  @override
  bool get exists => true;

  @override
  Json data() {
    dataCount++;
    return {..._data};
  }
}

/// Records the listeners of `snapshots()`, and the requests of `get()`.
class FakeQuery extends Fake implements Query<Json> {
  FakeQuery() : this._(null, null, [], []);
  FakeQuery._(
    this.limitValue,
    this.startAfterId,
    this.listeners,
    this.requests,
  );

  final int? limitValue;
  final String? startAfterId;
  final List<FakeListener> listeners;
  final List<FakeRequest> requests;

  @override
  Query<Json> limit(int limit) =>
      FakeQuery._(limit, startAfterId, listeners, requests);

  @override
  Query<Json> startAfterDocument(DocumentSnapshot documentSnapshot) =>
      FakeQuery._(limitValue, documentSnapshot.id, listeners, requests);

  @override
  Stream<QuerySnapshot<Json>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    final listener = FakeListener(limitValue);
    listeners.add(listener);
    return listener.controller.stream;
  }

  @override
  Future<QuerySnapshot<Json>> get([GetOptions? options]) {
    final request = FakeRequest(startAfterId, options!.source);
    requests.add(request);
    return request.completer.future;
  }
}

class FakeListener {
  FakeListener(this.limit);

  final int? limit;
  final StreamController<QuerySnapshot<Json>> controller =
      StreamController<QuerySnapshot<Json>>(sync: true);

  bool get isListening => controller.hasListener;

  void add(
    List<DocumentChange<Json>> changes, {
    List<String> ids = const [],
  }) => controller.add(
    FakeQuerySnapshot(
      docs: [for (final id in ids) FakeDocumentSnapshot('user/$id', {})],
      docChanges: changes,
    ),
  );
}

class FakeRequest {
  FakeRequest(this.startAfter, this.source);

  final String? startAfter;
  final Source source;
  final Completer<QuerySnapshot<Json>> completer = Completer();

  void complete(List<String> ids) => completer.complete(
    FakeQuerySnapshot(
      docs: [for (final id in ids) FakeDocumentSnapshot('user/$id', {})],
    ),
  );
}

class FakeQuerySnapshot extends Fake implements QuerySnapshot<Json> {
  FakeQuerySnapshot({this.docs = const [], this.docChanges = const []});

  @override
  final List<QueryDocumentSnapshot<Json>> docs;

  @override
  final List<DocumentChange<Json>> docChanges;
}

class FakeDocumentChange extends Fake implements DocumentChange<Json> {
  FakeDocumentChange.added(String id, this.newIndex)
    : type = DocumentChangeType.added,
      oldIndex = -1,
      doc = FakeDocumentSnapshot('user/$id', {});
  FakeDocumentChange.modified(String id, this.oldIndex, this.newIndex)
    : type = DocumentChangeType.modified,
      doc = FakeDocumentSnapshot('user/$id', {});
  FakeDocumentChange.removed(String id, this.oldIndex)
    : type = DocumentChangeType.removed,
      newIndex = -1,
      doc = FakeDocumentSnapshot('user/$id', {});

  @override
  final DocumentChangeType type;
  @override
  final int oldIndex;
  @override
  final int newIndex;
  @override
  final DocumentSnapshot<Json> doc;
}

class FakeStorage extends Fake implements FirebaseStorage {
  final List<FakeUploadTask> tasks = [];
  final List<String> deletedPaths = [];

  /// The error code of [Reference.delete].
  String? deleteError;
  String? emulator;

  @override
  Future<void> useStorageEmulator(
    String host,
    int port, {
    bool automaticHostMapping = true,
  }) async => emulator = '$host:$port';

  @override
  Reference ref([String? path]) => FakeReference(this, path ?? '');
}

class FakeReference extends Fake implements Reference {
  FakeReference(this._storage, this.fullPath);

  final FakeStorage _storage;

  @override
  final String fullPath;

  @override
  Reference child(String path) => FakeReference(_storage, path);

  @override
  UploadTask putBlob(dynamic blob, [SettableMetadata? metadata]) {
    final task = FakeUploadTask();
    _storage.tasks.add(task);
    return task;
  }

  @override
  Future<String> getDownloadURL() async => 'https://example.com/$fullPath';

  @override
  Future<void> delete() async {
    final error = _storage.deletedPaths.contains(fullPath)
        ? 'object-not-found'
        : _storage.deleteError;
    if (error != null) {
      throw FirebaseException(plugin: 'firebase_storage', code: error);
    }
    _storage.deletedPaths.add(fullPath);
  }
}

class FakeUploadTask extends Fake implements UploadTask {
  final StreamController<TaskSnapshot> controller =
      StreamController<TaskSnapshot>.broadcast(sync: true);
  final Completer<TaskSnapshot> completer = Completer();

  void complete() {
    completer.complete(FakeTaskSnapshot());
    unawaited(controller.close());
  }

  void fail(Object error) {
    completer.completeError(error);
    controller.addError(error);
    unawaited(controller.close());
  }

  @override
  Stream<TaskSnapshot> get snapshotEvents => controller.stream;

  @override
  Future<S> then<S>(
    FutureOr<S> Function(TaskSnapshot) onValue, {
    Function? onError,
  }) => completer.future.then(onValue, onError: onError);
}

class FakeTaskSnapshot extends Fake implements TaskSnapshot {}
