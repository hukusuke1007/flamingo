import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/credit_card.dart';
import 'package:flamingo_example/model/item.dart';
import 'package:flamingo_example/model/setting.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() {
  test('Should save documents when it is committed', () async {
    final userA = User()..name = 'hoge';
    final userB = User()..name = 'fuga';
    final batch = Batch()
      ..save(userA)
      ..save(userB);
    expect(batch.isAddedDocument, isTrue);
    expect(batch.addedDocumentCount, 2);
    expect(await documentAccessor.load<User>(User(id: userA.id)), isNull);

    await batch.commit();
    expect(batch.isAddedDocument, isFalse);
    final loadedA = await documentAccessor.load<User>(User(id: userA.id));
    final loadedB = await documentAccessor.load<User>(User(id: userB.id));
    expect(loadedA, isSameDocument(userA));
    expect(loadedA!.name, 'hoge');
    expect(loadedB, isSameDocument(userB));
    expect(loadedB!.name, 'fuga');
  });

  test('Should update and delete documents', () async {
    final userA = User()..name = 'hoge';
    final userB = User()..name = 'fuga';
    await (Batch()
          ..save(userA)
          ..save(userB))
        .commit();
    final createdAt = userA.createdAt;

    await (Batch()
          ..update(userA..name = 'hogehoge')
          ..delete(userB))
        .commit();
    final loaded = await documentAccessor.load<User>(User(id: userA.id));
    expect(loaded!.name, 'hogehoge');
    expect(loaded.createdAt, createdAt);
    expect(await documentAccessor.load<User>(User(id: userB.id)), isNull);
  });

  test('Should save, update and delete raw data', () async {
    final itemA = Item();
    final itemB = Item();
    await (Batch()
          ..saveRaw(<String, dynamic>{'name': 'a'}, itemA.reference)
          ..saveRaw(
            <String, dynamic>{'name': 'b'},
            itemB.reference,
            isTimestamp: true,
            createdFieldValueKey: itemB.createdFieldValueKey,
            updatedFieldValueKey: itemB.updatedFieldValueKey,
          ))
        .commit();
    final loadedA = await documentAccessor.load<Item>(Item(id: itemA.id));
    final loadedB = await documentAccessor.load<Item>(Item(id: itemB.id));
    expect(loadedA!.createdAt, isNull);
    expect(loadedB!.createdAt, isNotNull);

    await waitForNextTimestamp();
    await (Batch()
          ..deleteWithReference(itemA.reference)
          ..updateRaw(
            <String, dynamic>{'name': 'c'},
            itemB.reference,
            isTimestamp: true,
            updatedFieldValueKey: itemB.updatedFieldValueKey,
          ))
        .commit();
    expect(await documentAccessor.load<Item>(Item(id: itemA.id)), isNull);
    final updatedB = await documentAccessor.load<Item>(Item(id: itemB.id));
    expect(updatedB!.name, 'c');
    expect(updatedB.createdAt, loadedB.createdAt);
    expect(updatedB.updatedAt!.compareTo(loadedB.updatedAt!), isPositive);
  });

  test('Should use the specified reference', () async {
    final user = User();
    final setting = Setting()..isEnable = true;
    final reference = user.setting.ref.doc(setting.id);
    Future<Setting?> load() => documentAccessor.load<Setting>(
      Setting(id: setting.id, collectionRef: user.setting.ref),
    );

    await (Batch()..save(setting, reference: reference)).commit();
    expect((await load())!.isEnable, isTrue);

    setting.isEnable = false;
    await (Batch()..update(setting, reference: reference)).commit();
    expect((await load())!.isEnable, isFalse);

    await (Batch()..delete(setting, reference: reference)).commit();
    expect(await load(), isNull);
  });

  test('Should restore timestamps if the commit fails', () async {
    final user = User(collectionRef: deniedCollection);
    final batch = Batch()..save(user);
    expect(user.createdAt, isNotNull);
    await expectLater(batch.commit(), throwsA(isPermissionDenied));
    expect(user.createdAt, isNull);
    expect(user.updatedAt, isNull);
  });

  test('Should update the increment after the commit', () async {
    final card = CreditCard()..point.incrementValue = 1;
    final batch = Batch()..save(card);
    expect(card.point.value, isNull);
    expect(card.point.promisedValue, 1);
    await batch.commit();
    expect(card.point.incrementValue, isNull);
    expect(card.point.value, 1);
  });
}
