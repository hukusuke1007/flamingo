import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _User extends Document<_User> {
  _User({super.collectionRef})
    : super(
        id: 'a',
        collectionPath: collectionRef == null ? 'users' : null,
      );

  final List<ExecuteType> completed = [];
  Error? error;

  @override
  Map<String, dynamic> toData() => const <String, dynamic>{'name': 'hoge'};

  @override
  void onCompleted(ExecuteType executeType) {
    completed.add(executeType);
    if (error case final error?) {
      throw error;
    }
  }
}

void main() {
  late FakeFirestore firestore;
  setUp(() => firestore = setUpFakes());

  FakeWriteBatch lastBatch() => firestore.batches.last;

  test('Should write timestamps and call onCompleted', () async {
    final user = _User();
    await (Batch()..save(user)).commit();
    final createdAt = user.createdAt;
    expect(createdAt, isNotNull);
    expect(lastBatch().writes, [
      [
        'users/a',
        {'name': 'hoge', 'createdAt': createdAt, 'updatedAt': createdAt},
      ],
    ]);

    await (Batch()..update(user)).commit();
    expect(user.createdAt, createdAt);
    expect(lastBatch().writes, [
      [
        'users/a',
        {'name': 'hoge', 'updatedAt': user.updatedAt},
      ],
    ]);
    expect(user.completed, [ExecuteType.create, ExecuteType.update]);
  });

  group('If the commit fails', () {
    test('Should restore the timestamps of a new document', () async {
      final user = _User();
      final batch = Batch()
        ..save(user)
        ..update(user);
      expect(user.createdAt, isNotNull);
      lastBatch().error = StateError('failed');
      await expectLater(batch.commit(), throwsStateError);
      expect(user.createdAt, isNull);
      expect(user.updatedAt, isNull);
      expect(user.completed, isEmpty);
      expect(batch.addedDocumentCount, 0);
    });

    test('Should restore the timestamps of a saved document', () async {
      final at = Timestamp(1, 0);
      final user = _User()..setAt(createdAt: at, updatedAt: at);
      final batch = Batch()..update(user);
      lastBatch().error = StateError('failed');
      await expectLater(batch.commit(), throwsStateError);
      expect(user.createdAt, at);
      expect(user.updatedAt, at);
    });

    test('Should not restore the timestamps changed after that', () async {
      final user = _User();
      final batch = Batch()..save(user);
      lastBatch().error = StateError('failed');
      final at = Timestamp(1, 0);
      user.setAt(createdAt: at, updatedAt: at);
      await expectLater(batch.commit(), throwsStateError);
      expect(user.createdAt, at);
      expect(user.updatedAt, at);
    });
  });

  test('Should restore the documents by discard', () async {
    final user = _User();
    final batch = Batch()..save(user);
    expect(user.createdAt, isNotNull);
    batch.discard();
    expect(user.createdAt, isNull);
    expect(batch.isAddedDocument, isFalse);
    expect(() => batch.save(user), throwsStateError);
    await expectLater(batch.commit(), throwsStateError);
    expect(lastBatch().isCommitted, isFalse);
    expect(user.completed, isEmpty);

    // Nothing is restored after the commit.
    final committed = Batch()..save(user);
    await committed.commit();
    committed.discard();
    expect(user.createdAt, isNotNull);
  });

  test('Should call onCompleted of all documents if it throws', () async {
    final userA = _User()..error = StateError('failed');
    final userB = _User();
    final batch = Batch()
      ..save(userA)
      ..save(userB);
    await expectLater(batch.commit(), throwsStateError);
    expect(userA.completed, [ExecuteType.create]);
    expect(userB.completed, [ExecuteType.create]);
    expect(userA.createdAt, isNotNull);
  });

  group('Database', () {
    test('Should be that of the document', () async {
      final other = FakeFirestore(databaseId: 'other');
      final user = _User(collectionRef: other.collection('users'));
      await DocumentAccessor().save(user);
      expect(firestore.batches, isEmpty);
      expect(other.batches.single.writes.single.first, 'users/a');
    });

    test('Should not be mixed in the batch', () async {
      final other = FakeFirestore(databaseId: 'other');
      final batch = Batch()..save(_User());
      expect(
        () => batch.save(_User(collectionRef: other.collection('users'))),
        throwsArgumentError,
      );
      expect(batch.addedDocumentCount, 0);
      await expectLater(batch.commit(), throwsStateError);
      expect(firestore.batches.single.isCommitted, isFalse);
    });

    test('Should not be required for the empty batch', () async {
      await Batch().commit();
      expect(firestore.batches, isEmpty);
    });
  });

  group('Raw values', () {
    const values = <String, dynamic>{'name': 'hoge'};
    final reference = FakeDocumentReference('users/a');
    final isWritten = containsPair('name', 'hoge');

    test('Should not be changed by Batch', () {
      Batch()
        ..saveRaw(values, reference, isTimestamp: true)
        ..updateRaw(values, reference, isTimestamp: true);
      final [[_, saved], [_, updated]] = lastBatch().writes;
      expect(
        saved,
        allOf(isWritten, contains('createdAt'), contains('updatedAt')),
      );
      expect(
        updated,
        allOf(isWritten, isNot(contains('createdAt')), contains('updatedAt')),
      );
    });

    test('Should not be changed by DocumentAccessor', () async {
      await DocumentAccessor().saveRaw(
        values,
        reference,
        isTimestamp: true,
        createdFieldValueKey: 'created',
        updatedFieldValueKey: 'updated',
      );
      expect(
        lastBatch().writes.single[1],
        allOf(isWritten, contains('created'), contains('updated')),
      );
      await DocumentAccessor().updateRaw(
        values,
        reference,
        isTimestamp: true,
        updatedFieldValueKey: 'updated',
      );
      expect(
        lastBatch().writes.single[1],
        allOf(isWritten, contains('updated')),
      );
    });

    test('Should be written without timestamps by default', () async {
      await DocumentAccessor().saveRaw(values, reference);
      expect(lastBatch().writes.single[1], values);
    });
  });

  test('increment should not write a value which the type can not have', () {
    expect(
      DocumentAccessor().increment<int>(
        Increment<int>(value: 1),
        FakeDocumentReference('users/a'),
        value: 0.5,
        fieldName: 'point',
      ),
      throwsA(isA<TypeError>()),
    );
    expect(firestore.batches, isEmpty);
  });
}
