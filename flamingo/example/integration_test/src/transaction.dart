import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() {
  test('Should save, update and delete documents', () async {
    final created = User()..name = 'created';
    final updated = User()..name = 'before';
    final deleted = User()..name = 'deleted';
    await documentAccessor.save(updated);
    await documentAccessor.save(deleted);

    await RunTransaction.scope<void>((transaction) async {
      final snapshot = await transaction.get(updated.reference);
      final user = User(snapshot: snapshot);
      transaction
        ..set(created.reference, created.toData())
        ..update(
          updated.reference,
          <String, dynamic>{UserKey.name.value: '${user.name} after'},
        )
        ..delete(deleted.reference);
    });

    final loadedCreated = await documentAccessor.load<User>(
      User(id: created.id),
    );
    final loadedUpdated = await documentAccessor.load<User>(
      User(id: updated.id),
    );
    expect(loadedCreated!.name, 'created');
    expect(loadedUpdated!.name, 'before after');
    expect(await documentAccessor.load<User>(User(id: deleted.id)), isNull);
  });

  test('Should return the value of the handler', () async {
    final user = User()..name = 'hoge';
    await documentAccessor.save(user);
    final name = await RunTransaction.scope<String?>((transaction) async {
      final snapshot = await transaction.get(user.reference);
      return User(snapshot: snapshot).name;
    });
    expect(name, 'hoge');
  }, skip: kIsWeb);

  test('Should not write if the handler throws', () async {
    final user = User()..name = 'hoge';
    await expectLater(
      RunTransaction.scope<void>((transaction) {
        transaction.set(user.reference, user.toData());
        throw const FormatException();
      }),
      throwsA(anything),
    );
    expect(await documentAccessor.load<User>(User(id: user.id)), isNull);
  });
}
