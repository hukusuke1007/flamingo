import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeStorage storageInstance;
  late Storage storage;
  setUp(() {
    setUpFakes();
    storage = Storage();
    storageInstance = storage.storage as FakeStorage;
  });

  test('Should not throw if it is disposed while uploading', () async {
    storage.fetch();
    final snapshots = <TaskSnapshot>[];
    storage.uploader.listen(snapshots.add);
    final result = storage.saveBlob('path', Object(), filename: 'a');
    final task = storageInstance.tasks.single;
    task.controller.add(FakeTaskSnapshot());
    await pumpEventQueue();
    expect(snapshots, hasLength(1));

    storage.dispose();
    task.controller.add(FakeTaskSnapshot());
    task.complete();
    expect((await result).url, 'https://example.com/path/a');
    expect(snapshots, hasLength(1));
  });

  test('Should throw the error of the upload only from the future', () async {
    storage.fetch();
    final result = storage.saveBlob('path', Object());
    final isFailed = expectLater(result, throwsFormatException);
    storageInstance.tasks.single.fail(const FormatException());
    await isFailed;
    // An unhandled error fails the test.
    await pumpEventQueue();
  });

  test('Should copy the maps of the caller', () async {
    final metadata = {'page': '1'};
    final additionalData = <String, dynamic>{'page': 1};
    final result = storage.saveBlob(
      'path',
      Object(),
      metadata: metadata,
      additionalData: additionalData,
    );
    storageInstance.tasks.single.complete();
    final file = await result;
    metadata['page'] = '2';
    additionalData['page'] = 2;
    expect(file.metadata, {'page': '1'});
    expect(file.additionalData, {'page': 1});
  });

  test('deleteWithDoc should be able to be called again', () async {
    final firestore = Flamingo.instance.firestore as FakeFirestore;
    // The document was not updated because of an error.
    storageInstance.deletedPaths.add('path/a');
    final file = StorageFile(name: 'a', path: 'path/a', url: 'url');
    await storage.deleteWithDoc(
      FakeDocumentReference('users/a'),
      'file',
      file,
      isNotNull: false,
    );
    expect(file.isDeleted, isTrue);
    expect(firestore.batches.single.writes, [
      [
        'users/a',
        {'file': null},
      ],
    ]);
  });

  test('deleteWithDoc should not change the document if it fails', () async {
    storageInstance.deleteError = 'unauthorized';
    final file = StorageFile(name: 'a', path: 'path/a', url: 'url');
    await expectLater(
      storage.deleteWithDoc(FakeDocumentReference('users/a'), 'file', file),
      throwsA(isA<FirebaseException>()),
    );
    expect(file.isDeleted, isFalse);
    expect((firestoreInstance as FakeFirestore).batches, isEmpty);
  });

  test('StorageFile should not share the nested maps of the caller', () {
    final nested = <String, dynamic>{'key': 1};
    final file = StorageFile(
      name: 'a',
      path: 'b',
      url: 'c',
      additionalData: <String, dynamic>{'nested': nested},
    );
    nested['key'] = 2;
    expect(file.additionalData, {
      'nested': {'key': 1},
    });
  });

  test('StorageFile.copy should not share the maps', () {
    final file = StorageFile(
      name: 'a',
      path: 'b',
      url: 'c',
      mimeType: mimeTypePng,
      additionalData: <String, dynamic>{
        'nested': <String, dynamic>{'key': 1},
      },
      metadata: {'key': 'value'},
    );
    final copy = file.copy();
    expect(copy.toJson(), file.toJson());
    (copy.additionalData!['nested'] as Map)['key'] = 2;
    copy.metadata!['key'] = 'changed';
    copy.deleted();
    expect(file.additionalData, {
      'nested': {'key': 1},
    });
    expect(file.metadata, {'key': 'value'});
    expect(file.isDeleted, isFalse);
    expect(copy.copy().isDeleted, isTrue);
  });

  test('StorageFile should be created without optional values', () {
    final file = StorageFile.fromJson(<String, dynamic>{
      'name': 'a',
      'path': 'path/a',
      'url': 'url',
      'metadata': <Object?, Object?>{'key': 'value'},
    });
    expect(file.mimeType, mimeTypeApplicationOctetStream);
    expect(file.additionalData, isNull);
    expect(file.metadata, {'key': 'value'});
  });
}
