import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _User extends Document<_User> {
  _User({
    super.id,
    super.documentPath,
    super.collectionPath,
    super.collectionRef,
    super.snapshot,
    super.values,
  });

  String? name;

  @override
  void fromData(Map<String, dynamic> data) =>
      name = valueFromKey<String?>(data, 'name', defaultValue: null);

  // It must not affect the collection name.
  @override
  String toString() => 'User($id)';
}

class _Named extends Document<_Named> {
  @override
  String get modelName => 'custom';
}

/// The class whose name is changed by the build.
class _Obfuscated extends Document<_Obfuscated> {
  _Obfuscated({super.id, super.values, super.snapshot});

  @override
  String get modelName => throw UnsupportedError('');
}

Matcher _hasReference(String path) {
  final segments = path.split('/');
  return isA<_User>()
      .having((d) => d.id, 'id', segments.last)
      .having((d) => d.reference.path, 'reference', path)
      .having((d) => d.documentPath, 'documentPath', path)
      .having(
        (d) => d.collectionPath,
        'collectionPath',
        segments.sublist(0, segments.length - 1).join('/'),
      )
      .having(
        (d) => d.collectionRef.path,
        'collectionRef',
        segments.sublist(0, segments.length - 1).join('/'),
      );
}

void main() {
  setUp(setUpFakes);

  group('Collection name', () {
    test('Should be the class name even if toString is overridden', () {
      expect(_User(id: 'a'), _hasReference('_user/a'));
      expect(_User().modelName, '_user');
      expect(Document.path<_User>(), '_user');
      expect(Document.path<_User>(id: 'a'), '_user/a');
    });

    test('Should be modelName if it is overridden', () {
      expect(_Named().collectionPath, 'custom');
    });
  });

  group('Without the collection name', () {
    test('Should throw only when the reference is used', () {
      final document = _Obfuscated(id: 'a', values: {'createdAt': null});
      expect(document.id, 'a');
      expect(() => document.reference, throwsUnsupportedError);
      expect(() => document.collectionPath, throwsUnsupportedError);
      expect(() => _Obfuscated().id, throwsUnsupportedError);
    });

    test('Should be able to load and save by the snapshot', () async {
      final snapshot = FakeDocumentSnapshot('users/a', {});
      expect(_Obfuscated(snapshot: snapshot).documentPath, 'users/a');
      expect((_Obfuscated()..setSnapshot(snapshot)).id, 'a');
      final batch = Batch()..save(_Obfuscated(), reference: snapshot.reference);
      await batch.commit();
    });
  });

  group('Constructor', () {
    final snapshot = FakeDocumentSnapshot('users/a', {'name': 'hoge'});

    test('Should use the specified collection', () {
      expect(_User(documentPath: 'x/a'), _hasReference('x/a'));
      expect(_User(id: 'a', collectionPath: 'x/y/z'), _hasReference('x/y/z/a'));
      expect(
        _User(id: 'a', collectionRef: FakeCollectionReference('x')),
        _hasReference('x/a'),
      );
    });

    test('Should use the reference of the snapshot', () {
      final user = _User(snapshot: snapshot);
      expect(user, _hasReference('users/a'));
      expect(user.name, 'hoge');
    });

    test('Should give priority to the collection over the snapshot', () {
      final user = _User(snapshot: snapshot, collectionPath: 'x');
      expect(user, _hasReference('x/a'));
      expect(user.name, 'hoge');
    });

    test('Should give priority to documentPath over the snapshot', () {
      final user = _User(snapshot: snapshot, documentPath: 'x/b');
      expect(user, _hasReference('x/b'));
      expect(user.name, 'hoge');
    });
  });

  test('Should decode the snapshot only once', () {
    final snapshot = FakeDocumentSnapshot('users/a', {'name': 'hoge'});
    _User(snapshot: snapshot);
    expect(snapshot.dataCount, 1);
  });

  test('Should use the same reference every time', () {
    final user = _User();
    expect(user.id, user.id);
    expect(user.documentPath, '_user/${user.id}');
    final loaded = _User()
      ..setSnapshot(FakeDocumentSnapshot('users/a', {'name': 'hoge'}));
    expect(loaded, _hasReference('_user/a'));
  });

  test('setSnapshot should change the reference with the ID', () {
    final user = _User(collectionPath: 'users')
      ..setSnapshot(FakeDocumentSnapshot('users/a', {'name': 'hoge'}));
    expect(user, _hasReference('users/a'));
    expect(user.name, 'hoge');
  });

  test('Should load timestamps of Cloud Functions', () {
    final user = _User(
      values: <String, dynamic>{
        'createdAt': <Object?, Object?>{'_seconds': 1, '_nanoseconds': 2},
        'updatedAt': Timestamp(3, 4),
      },
    );
    expect(user.createdAt, Timestamp(1, 2));
    expect(user.updatedAt, Timestamp(3, 4));
  });

  test('Sub collections should follow the reference of the parent', () {
    final user = _User(collectionPath: 'users');
    final setting = Collection<_User>(user, 'setting');
    final counter = Counter(user, 'counter', 1);
    user.setSnapshot(FakeDocumentSnapshot('users/a', {}));
    expect(setting.path, 'users/a/setting');
    expect(setting.ref.path, 'users/a/setting');
    expect(counter.path, 'users/a');
    expect(counter.parentRef.path, 'users/a');
  });

  test('copyMetadata should take over the reference and the timestamps', () {
    final user = _User(id: 'a', collectionPath: 'users')
      ..setAt(createdAt: Timestamp(1, 0), updatedAt: Timestamp(2, 0));
    final copy = _User()..copyMetadata(user);
    expect(copy, _hasReference('users/a'));
    expect(copy.createdAt, Timestamp(1, 0));
    expect(copy.updatedAt, Timestamp(2, 0));
    copy.setAt();
    expect(user.createdAt, Timestamp(1, 0));
  });
}
