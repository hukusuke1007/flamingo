import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _NoBucketStorage extends FakeStorage {
  @override
  Future<void> useStorageEmulator(
    String host,
    int port, {
    bool automaticHostMapping = true,
  }) async =>
      throw FirebaseException(plugin: 'firebase_storage', code: 'no-bucket');
}

void main() {
  test('Should throw StateError before the initialization', () {
    expect(() => firestoreInstance, throwsStateError);
    expect(() => rootReference, throwsStateError);
  });

  test('Should apply settings to the specified instance', () {
    final firestore = FakeFirestore();
    Flamingo.overrideWithSetting(
      firestoreInstance: firestore,
      storageInstance: FakeStorage(),
      settings: const Settings(cacheSizeBytes: 1048576),
      rootPath: 'version/1',
      isWebCache: true,
    );
    expect(firestore.settings.cacheSizeBytes, 1048576);
    expect(firestoreInstance, same(firestore));
    expect(rootReference.path, 'version/1');
    expect(collectionReference('user').path, 'version/1/user');
  });

  test('Should not connect to the emulator after using Firestore', () async {
    final firestore = FakeFirestore();
    final storage = FakeStorage();
    void setUpFlamingo() => Flamingo.overrideWithSetting(
      firestoreInstance: firestore,
      storageInstance: storage,
      isWebCache: false,
    );
    setUpFlamingo();
    await Flamingo.configureEmulator(firestorePort: 1, storagePort: 2);
    expect(firestore.settings.host, 'localhost:1');
    expect(storage.emulator, 'localhost:2');

    // The path is specified, so rootReference is not used.
    Document<void>(collectionPath: 'users');
    setUpFlamingo();
    await expectLater(
      Flamingo.configureEmulator(firestorePort: 3),
      throwsStateError,
    );
    expect(firestore.settings.host, 'localhost:1');
  });

  test('Should connect to the emulator after changing the settings', () async {
    final firestore = setUpFakes();
    firestoreInstance.settings = const Settings(cacheSizeBytes: 1048576);
    await Flamingo.configureEmulator(firestorePort: 1);
    expect(firestore.settings.host, 'localhost:1');
  });

  test('Should connect to the emulator without the bucket', () async {
    final firestore = FakeFirestore();
    Flamingo.overrideWithSetting(
      firestoreInstance: firestore,
      storageInstance: _NoBucketStorage(),
      isWebCache: false,
    );
    await Flamingo.configureEmulator(firestorePort: 1);
    expect(firestore.settings.host, 'localhost:1');
  });

  test('DistributedCounter should use the database of the document', () async {
    final firestore = setUpFakes();
    final other = FakeFirestore(databaseId: 'other');
    final parent = Document<DocumentType>(
      id: 'a',
      collectionRef: other.collection('scores'),
    );
    await DistributedCounter().create(Counter(parent, 'counter', 2));
    expect(firestore.batches, isEmpty);
    expect(other.batches.single.writes.map((write) => write.first), [
      'scores/a',
      'scores/a/counter/0',
      'scores/a/counter/1',
    ]);
  });

  test('Should not hide Type of dart:core', () {
    expect(<Type>[String], [String]);
  });
}
