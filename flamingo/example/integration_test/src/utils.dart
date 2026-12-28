import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

final documentAccessor = DocumentAccessor();

/// Matches the document which has the same ID and path as [expected].
Matcher isSameDocument(Document<dynamic> expected) => isA<Document<dynamic>>()
    .having((d) => d.id, 'id', expected.id)
    .having((d) => d.documentPath, 'documentPath', expected.documentPath)
    .having((d) => d.reference.path, 'reference', expected.reference.path)
    .having(
      (d) => d.collectionRef.path,
      'collectionRef',
      expected.collectionRef.path,
    );

/// Matches the file which has the same values as [expected].
Matcher isSameFile(StorageFile expected) => isA<StorageFile>().having(
  (file) => file.toJson(),
  'json',
  expected.toJson(),
);

/// Returns the raw data in Firestore.
Future<Map<String, dynamic>?> loadRaw(Document<dynamic> document) async =>
    (await document.reference.get()).data();

/// A collection which is used only by one test.
CollectionReference<Map<String, dynamic>> createCollection() =>
    rootReference.collection('test_${Helper.randomString(length: 20)}');

/// Waits for the clock to move, so the next timestamp is newer.
Future<void> waitForNextTimestamp() =>
    Future<void>.delayed(const Duration(milliseconds: 10));
