import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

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

  test('Should not hide Type of dart:core', () {
    expect(<Type>[String], [String]);
  });
}
