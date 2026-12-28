import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/address.dart';
import 'package:flamingo_example/model/credit_card.dart';
import 'package:flamingo_example/model/medal.dart';
import 'package:flamingo_example/model/nested_sample.dart';
import 'package:flamingo_example/model/owner.dart';
import 'package:flamingo_example/model/post.dart';
import 'package:flamingo_example/model/score.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

void main() {
  test('Should change only the specified values of the copy', () async {
    final user = User(collectionRef: createCollection())
      ..name = 'hoge'
      ..note = 'note';
    await documentAccessor.save(user);

    final copy = user.copyWith(name: 'fuga');
    expect(copy, isNot(same(user)));
    expect(copy, isSameDocument(user));
    expect(copy.name, 'fuga');
    expect(copy.note, 'note');
    expect(copy.createdAt, user.createdAt);
    expect(copy.setting.ref.path, user.setting.ref.path);
    expect(user.name, 'hoge');

    await documentAccessor.save(copy);
    expect(await loadRaw(user), containsPair('name', 'fuga'));
    expect(copy.createdAt, user.createdAt);
  });

  test('Should clear the value by null', () {
    final user = User()
      ..name = 'hoge'
      ..note = 'note';
    final copy = user.copyWith(name: null);
    expect(copy.name, isNull);
    expect(copy.note, 'note');
    expect(user.name, 'hoge');
  });

  test('Should not share the models', () {
    final owner = Owner()
      ..address = Address(country: 'japan')
      ..medals = [Medal(name: 'gold')];
    final copy = owner.copyWith();
    copy.address!.country = 'usa';
    copy.medals!.first.name = 'silver';
    copy.medals!.add(Medal(name: 'bronze'));
    expect(owner.address!.country, 'japan');
    expect(owner.medals!.map((medal) => medal.name), ['gold']);
    // The model can be copied by itself.
    expect(copy.address!.copyWith(postCode: '0000').toData(), {
      'postCode': '0000',
      'country': 'usa',
    });
  });

  test('Should not share the nested collections', () {
    final sample = NestedSample()
      ..name = 'hoge'
      ..tags = {'a'}
      ..listMap = {
        'a': [1],
      }
      ..mapMap = {
        'a': {'b': 1},
      };
    final copy = sample.copyWith();
    copy.tags.add('b');
    copy.listMap!['a']!.add(2);
    copy.mapMap['a']!['b'] = 2;
    expect(sample.tags, {'a'});
    expect(sample.listMap, {
      'a': [1],
    });
    expect(sample.mapMap, {
      'a': {'b': 1},
    });
  });

  test('Should not share the increment', () async {
    final card = CreditCard();
    await documentAccessor.save(card);
    final copy = card.copyWith();
    copy.point.incrementValue = 1;
    await documentAccessor.update(card);
    expect(card.point.value, isNull);
    await documentAccessor.update(copy);
    expect(copy.point.value, 1);
    expect(card.point.value, isNull);
    expect(await loadRaw(card), containsPair('point', 1));
  });

  test('Should not share the file', () {
    final post = Post()
      ..file = StorageFile(
        name: 'a',
        path: 'path/a',
        url: 'https://example.com/a',
        additionalData: <String, dynamic>{'key': 1},
      );
    final copy = post.copyWith();
    expect(copy.file, isSameFile(post.file!));
    copy.file!.additionalData!['key'] = 2;
    copy.file!.deleted();
    expect(post.file!.additionalData, {'key': 1});
    expect(post.file!.isDeleted, isFalse);
  });

  test('Should take over the count of the counter', () {
    final score = Score()..counter.setCount(3);
    final copy = score.copyWith();
    expect(copy.counter.count, 3);
    copy.counter.setCount(4);
    expect(score.counter.count, 3);
    expect(copy.counter.path, score.counter.path);
  });
}
