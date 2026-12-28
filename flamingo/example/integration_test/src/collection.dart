import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/count.dart';
import 'package:flamingo_example/model/ranking.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

/// Saves users whose names are `00`, `01`...
Future<void> _saveUsers(
  CollectionReference<Map<String, dynamic>> collectionRef,
  int count,
) async {
  final batch = Batch();
  for (var i = 0; i < count; i++) {
    batch.save(_createUser(collectionRef, i));
  }
  await batch.commit();
}

User _createUser(
  CollectionReference<Map<String, dynamic>> collectionRef,
  int index,
) {
  final name = '$index'.padLeft(2, '0');
  return User(id: name, collectionRef: collectionRef)..name = name;
}

List<String> _names(int start, int end) => [
  for (var i = start; i < end; i++) '$i'.padLeft(2, '0'),
];

/// Matches the list of users which have [names].
Matcher _hasNames(List<String> names) =>
    isA<List<User>>().having((d) => d.map((e) => e.name), 'names', names);

void main() {
  test('Should decode documents from the snapshot and values', () async {
    final path = Document.path<User>();
    expect(path, User().collectionPath);
    final user = User()..name = 'hoge';
    await documentAccessor.save(user);

    final snapshot = await firestoreInstance
        .collection(path)
        .where(FieldPath.documentId, isEqualTo: user.id)
        .get();
    final item = snapshot.docs.single;
    expect(User(snapshot: item), isSameDocument(user));
    expect(User(snapshot: item).name, 'hoge');
    expect(User(id: item.id, values: item.data()), isSameDocument(user));
    expect(User(id: item.id, values: item.data()).name, 'hoge');
  });

  test('Should save and load the sub collection', () async {
    final ranking = Ranking()..title = 'userRanking';
    final collectionRef = ranking.count!.ref;
    final countA = Count(id: '0', collectionRef: collectionRef)..count = 10;
    final countB = Count(id: '1', collectionRef: collectionRef)..count = 100;
    await (Batch()
          ..save(ranking)
          ..save(countA)
          ..save(countB))
        .commit();

    expect(collectionRef.path, '${ranking.documentPath}/count');
    final snapshot = await collectionRef.get();
    final counts = snapshot.docs.map((d) => Count(snapshot: d)).toList();
    expect(counts, [isSameDocument(countA), isSameDocument(countB)]);
    expect(counts.map((d) => d.count), [10, 100]);

    final loaded = await documentAccessor.load<Count>(
      Count(id: '1', collectionRef: collectionRef),
    );
    expect(loaded!.count, 100);
  });

  group('CollectionPaging', () {
    test('Should load pages', () async {
      final collectionRef = createCollection();
      await _saveUsers(collectionRef, 5);
      final paging = CollectionPaging<User>(
        query: collectionRef.orderBy('name'),
        limit: 2,
        decode: (snap) => User(snapshot: snap),
      );
      expect(await paging.load(), _hasNames(_names(0, 2)));
      expect(await paging.loadMore(), _hasNames(_names(2, 4)));
      expect(await paging.loadMore(), _hasNames(_names(4, 5)));
      expect(await paging.loadMore(), isEmpty);
      // Back to the first page
      expect(await paging.load(), _hasNames(_names(0, 2)));
      expect(await paging.loadMore(), _hasNames(_names(2, 4)));
    });

    test('Should load from the cache first', () async {
      final collectionRef = createCollection();
      await _saveUsers(collectionRef, 3);
      final paging = CollectionPaging<User>(
        query: collectionRef.orderBy('name'),
        decode: (snap) => User(snapshot: snap),
      );
      final caches = <List<User>>[];
      final users = await paging.load(fromCache: caches.add);
      expect(caches, [_hasNames(_names(0, 3))]);
      expect(users, _hasNames(_names(0, 3)));
    });

    test('Should support the collection group', () async {
      final ranking = Ranking();
      final value = DateTime.now().millisecondsSinceEpoch;
      final count = Count(collectionRef: ranking.count!.ref)..count = value;
      await documentAccessor.save(count);
      final paging = CollectionPaging<Count>(
        query: firestoreInstance
            .collectionGroup('count')
            .where('count', isEqualTo: value),
        decode: (snap) => Count(snapshot: snap),
      );
      expect(await paging.load(), [isSameDocument(count)]);
    });
  });

  group('CollectionPagingListener', () {
    CollectionPagingListener<User> createListener(
      CollectionReference<Map<String, dynamic>> collectionRef, {
      int? initialLimit,
      int? pagingLimit,
    }) {
      final listener = CollectionPagingListener<User>(
        query: collectionRef.orderBy('name'),
        initialLimit: initialLimit,
        pagingLimit: pagingLimit,
        decode: (snap) => User(snapshot: snap),
      );
      addTearDown(listener.dispose);
      return listener;
    }

    test('Should load pages', () async {
      final collectionRef = createCollection();
      await _saveUsers(collectionRef, 5);
      final listener = createListener(
        collectionRef,
        initialLimit: 2,
        pagingLimit: 2,
      )..fetch();
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(_names(0, 2))),
      );
      expect(listener.hasMore, isTrue);
      expect(listener.count, 2);
      final firstPage = listener.data.value;

      listener.loadMore();
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(_names(0, 4))),
      );
      expect(firstPage, _hasNames(_names(0, 2)));
      expect(listener.hasMore, isTrue);

      listener.loadMore();
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(_names(0, 5))),
      );
      expect(listener.hasMore, isFalse);
    });

    test('Should listen to changes', () async {
      final collectionRef = createCollection();
      await _saveUsers(collectionRef, 2);
      final listener = createListener(collectionRef, initialLimit: 20);
      final changes = <(DocumentChangeType, String)>[];
      listener.docChanges.listen(
        (event) => changes.addAll(
          event.map((d) => (d.docChange.type, d.doc.id)),
        ),
      );
      listener.fetch();
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(['00', '01'])),
      );

      final user = _createUser(collectionRef, 2);
      await documentAccessor.save(user);
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(['00', '01', '02'])),
      );

      // Move to the first
      await documentAccessor.update(user..name = '-');
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(['-', '00', '01'])),
      );

      await documentAccessor.delete(user);
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(['00', '01'])),
      );
      expect(
        changes,
        containsAllInOrder(<Object>[
          (DocumentChangeType.added, '02'),
          (DocumentChangeType.modified, '02'),
          (DocumentChangeType.removed, '02'),
        ]),
      );
    });

    test('Should listen to all documents without limit', () async {
      final collectionRef = createCollection();
      await _saveUsers(collectionRef, 3);
      final listener = createListener(collectionRef)..fetch();
      await expectLater(
        listener.data,
        emitsThrough(_hasNames(_names(0, 3))),
      );
      expect(listener.hasMore, isFalse);
    });

    test('Should load only one page if loadMore is repeated', () async {
      final collectionRef = createCollection();
      await _saveUsers(collectionRef, 7);
      final listener = createListener(
        collectionRef,
        initialLimit: 2,
        pagingLimit: 2,
      )..fetch();
      await expectLater(listener.data, emitsThrough(_hasNames(_names(0, 2))));
      listener
        ..loadMore()
        ..loadMore();
      await expectLater(listener.data, emitsThrough(_hasNames(_names(0, 4))));
      await pumpEventQueue();
      expect(listener.count, 4);
    });

    test('Should add the error of Firestore to data', () async {
      final listener = createListener(deniedCollection)..fetch();
      await expectLater(
        listener.data,
        emitsInOrder(<Object>[isEmpty, emitsError(isPermissionDenied)]),
      );
    });

    test('Should close the streams by dispose', () async {
      final listener = CollectionPagingListener<User>(
        query: createCollection().orderBy('name'),
        initialLimit: 2,
        decode: (snap) => User(snapshot: snap),
      )..fetch();
      final isDone = expectLater(listener.data, emitsThrough(emitsDone));
      final isChangesDone = expectLater(
        listener.docChanges,
        emitsThrough(emitsDone),
      );
      await listener.dispose();
      await isDone;
      await isChangesDone;
    });
  });
}
