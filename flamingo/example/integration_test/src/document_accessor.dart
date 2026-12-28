import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/item.dart';
import 'package:flamingo_example/model/public/index.dart' as public;
import 'package:flamingo_example/model/shop/cart.dart';
import 'package:flamingo_example/model/shop/shop.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() {
  group('save', () {
    test('Should save the document and load it', () async {
      final user = User()
        ..name = 'hoge'
        ..isValue = true;
      await documentAccessor.save(user);

      final loaded = await documentAccessor.load<User>(User(id: user.id));
      expect(loaded, isSameDocument(user));
      expect(loaded!.name, 'hoge');
      expect(loaded.isValue, isTrue);
      expect(loaded.createdAt, isNotNull);
      expect(loaded.createdAt, user.createdAt);
      expect(loaded.updatedAt, user.updatedAt);
    });

    test('Should merge the document of the same ID', () async {
      final user = User()..name = 'hoge';
      await documentAccessor.save(user);
      await documentAccessor.save(User(id: user.id)..note = 'note');

      final loaded = await documentAccessor.load<User>(User(id: user.id));
      expect(loaded!.name, 'hoge');
      expect(loaded.note, 'note');
    });

    // https://github.com/hukusuke1007/flamingo/issues/39
    test('Should not change createdAt of the existing document', () async {
      final user = User()..name = 'hoge';
      await documentAccessor.save(user);
      final loaded = await documentAccessor.load<User>(User(id: user.id));
      final createdAt = loaded!.createdAt;
      final updatedAt = loaded.updatedAt;

      await waitForNextTimestamp();
      await documentAccessor.save(loaded..name = 'fuga');
      expect(loaded.createdAt, createdAt);

      final saved = await documentAccessor.load<User>(User(id: user.id));
      expect(saved!.name, 'fuga');
      expect(saved.createdAt, createdAt);
      expect(saved.updatedAt!.compareTo(updatedAt!), isPositive);
    });
  });

  group('load', () {
    test('Should return null if the document does not exist', () async {
      final caches = <User?>[];
      final user = await documentAccessor.load<User>(
        User(),
        fromCache: caches.add,
      );
      expect(user, isNull);
      expect(caches, [isNull]);
      expect(await documentAccessor.loadCache<User>(User()), isNull);
      expect(await documentAccessor.loadCacheOnly<User>(User()), isNull);
    });

    test('Should load from the cache', () async {
      final user = User()..name = 'hoge';
      await documentAccessor.save(user);

      final caches = <User?>[];
      await documentAccessor.load<User>(
        User(id: user.id),
        fromCache: caches.add,
      );
      expect(caches, [isSameDocument(user)]);

      final cache = await documentAccessor.loadCache<User>(User(id: user.id));
      expect(cache, isSameDocument(user));
      expect(cache!.name, 'hoge');
      final cacheOnly = await documentAccessor.loadCacheOnly<User>(
        User(id: user.id),
      );
      expect(cacheOnly!.name, 'hoge');
    });
  });

  group('update', () {
    test('Should update only the specified fields', () async {
      final user = User()
        ..name = 'hoge'
        ..note = 'note';
      await documentAccessor.save(user);
      await documentAccessor.update(User(id: user.id)..name = 'fuga');

      final loaded = await documentAccessor.load<User>(User(id: user.id));
      expect(loaded, isSameDocument(user));
      expect(loaded!.name, 'fuga');
      expect(loaded.note, 'note');
    });

    // https://github.com/hukusuke1007/flamingo/issues/39
    test('Should not clear createdAt of the instance', () async {
      final user = User()..name = 'hoge';
      await documentAccessor.save(user);
      final createdAt = user.createdAt;
      final updatedAt = user.updatedAt;

      await waitForNextTimestamp();
      await documentAccessor.update(user..name = 'fuga');
      expect(user.createdAt, isNotNull);
      expect(user.createdAt, createdAt);
      expect(user.updatedAt!.compareTo(updatedAt!), isPositive);

      final loaded = await documentAccessor.load<User>(User(id: user.id));
      expect(loaded!.createdAt, createdAt);
      expect(loaded.updatedAt, user.updatedAt);
    });

    test('Should fail if the document does not exist', () async {
      await expectLater(
        documentAccessor.update(User()..name = 'hoge'),
        throwsA(
          isA<FirebaseException>().having((e) => e.code, 'code', 'not-found'),
        ),
      );
    });
  });

  test('delete should remove the document', () async {
    final user = User()..name = 'hoge';
    await documentAccessor.save(user);
    await documentAccessor.delete(User(id: user.id));
    expect(await documentAccessor.load<User>(User(id: user.id)), isNull);
  });

  group('Raw', () {
    test('Should save, update and delete raw data', () async {
      final user = User()..name = 'hoge';
      await documentAccessor.saveRaw(user.toData(), user.reference);
      final saved = await documentAccessor.load<User>(User(id: user.id));
      expect(saved, isSameDocument(user));
      expect(saved!.name, 'hoge');
      expect(saved.createdAt, isNull);

      await documentAccessor.updateRaw(
        <String, dynamic>{UserKey.name.value: 'fuga'},
        user.reference,
        isTimestamp: true,
      );
      final updated = await documentAccessor.load<User>(User(id: user.id));
      expect(updated!.name, 'fuga');
      expect(updated.createdAt, isNull);
      expect(updated.updatedAt, isNotNull);

      await documentAccessor.deleteWithReference(user.reference);
      expect(await documentAccessor.load<User>(User(id: user.id)), isNull);
    });
  });

  test('Should use the custom keys of createdAt and updatedAt', () async {
    final item = Item()..name = 'item';
    await documentAccessor.save(item);
    final data = await loadRaw(item);
    expect(data!.keys, unorderedEquals(['name', 'createdDate', 'updatedDate']));

    final loaded = await documentAccessor.load<Item>(Item(id: item.id));
    expect(loaded!.createdAt, item.createdAt);

    final raw = Item();
    await documentAccessor.saveRaw(
      <String, dynamic>{ItemKey.name.value: 'raw'},
      raw.reference,
      isTimestamp: true,
      createdFieldValueKey: raw.createdFieldValueKey,
      updatedFieldValueKey: raw.updatedFieldValueKey,
    );
    final loadedRaw = await documentAccessor.load<Item>(Item(id: raw.id));
    expect(loadedRaw!.name, 'raw');
    expect(loadedRaw.createdAt, isNotNull);
    expect(loadedRaw.updatedAt, isNotNull);
  });

  test('Should read the timestamps of the map from Cloud Functions', () {
    const seconds = 1575163645;
    const nanoseconds = 648000000;
    final map = {'_seconds': seconds, '_nanoseconds': nanoseconds};
    final now = Timestamp.now();
    final user = User(
      values: {
        UserKey.editAt.value: map,
        UserKey.clearAt.value: now,
        documentCreatedAtKey: map,
        documentUpdatedAtKey: map,
      },
    );
    expect(user.editAt, Timestamp(seconds, nanoseconds));
    expect(user.clearAt, now);
    expect(user.createdAt, Timestamp(seconds, nanoseconds));
    expect(user.updatedAt, Timestamp(seconds, nanoseconds));
  });

  test('Should load by documentPath and collectionPath', () async {
    final shop = Shop();
    shop
      ..cart = Cart(ref: shop.documentPath, collectionRef: shop.collectionPath)
      ..carts = [Cart(ref: 'a'), Cart(ref: 'b')];
    await documentAccessor.save(shop);

    for (final target in [
      Shop(documentPath: shop.documentPath),
      Shop(id: shop.id, collectionPath: shop.collectionPath),
      Shop(id: shop.id, collectionRef: shop.collectionRef),
    ]) {
      final loaded = await documentAccessor.load<Shop>(target);
      expect(loaded, isSameDocument(shop));
      expect(loaded!.cart!.ref, shop.documentPath);
      expect(loaded.cart!.collectionRef, shop.collectionPath);
      expect(loaded.carts!.map((d) => d.ref), ['a', 'b']);
    }

    await documentAccessor.delete(Shop(documentPath: shop.documentPath));
    expect(await documentAccessor.load<Shop>(Shop(id: shop.id)), isNull);
  });

  test('Should save the fields of the extended document', () async {
    final user = public.User()..name = 'hoge';
    expect(user.collectionPath, 'public/v1/users');
    await documentAccessor.save(user);

    final loaded = await documentAccessor.load<public.User>(
      public.User(id: user.id),
    );
    expect(loaded, isSameDocument(user));
    expect(loaded!.domain, 'public');
    expect(loaded.name, 'hoge');
  });

  test('Should listen to the document', () async {
    final user = User();
    final names = user.reference
        .snapshots()
        .map((snap) => snap.exists ? User(snapshot: snap).name : null)
        .asBroadcastStream();
    // Wait for each change since Firestore may skip the intermediate states.
    Future<void> expectName(
      Object? name,
      Future<void> Function() action,
    ) async {
      final expectation = expectLater(names, emitsThrough(name));
      await action();
      await expectation;
    }

    await expectName('hoge', () => documentAccessor.save(user..name = 'hoge'));
    await expectName(
      'fuga',
      () => documentAccessor.update(user..name = 'fuga'),
    );
    await expectName(isNull, () => documentAccessor.delete(user));
  });
}
