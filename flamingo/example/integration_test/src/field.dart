import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/address.dart';
import 'package:flamingo_example/model/list_sample.dart';
import 'package:flamingo_example/model/map_sample.dart';
import 'package:flamingo_example/model/medal.dart';
import 'package:flamingo_example/model/model_sample.dart';
import 'package:flamingo_example/model/nested_sample.dart';
import 'package:flamingo_example/model/owner.dart';
import 'package:flamingo_example/model/point.dart';
import 'package:flamingo_example/model/profile.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

StorageFile _file(String name) => StorageFile(
  name: name,
  path: 'path/$name',
  url: 'https://example.com/$name',
  mimeType: mimeTypePng,
);

void main() {
  // https://github.com/hukusuke1007/flamingo/issues/34
  group('Non-nullable', () {
    test('Should use the initial value if the field is missing', () async {
      final profile = Profile();
      await documentAccessor.saveRaw(
        <String, dynamic>{'other': 1},
        profile.reference,
      );

      final loaded = await documentAccessor.load<Profile>(
        Profile(id: profile.id),
      );
      expect(loaded!.name, 'no name');
      expect(loaded.isEnabled, isFalse);
      expect(loaded.level, 1);
      expect(loaded.rate, 0.5);
      expect(loaded.startAt, Timestamp(0, 0));
      expect(loaded.tags, isEmpty);
      expect(loaded.scores, {'first': 0});
      expect(loaded.address.country, 'japan');
      expect(loaded.histories, isEmpty);
      expect(loaded.files, isEmpty);
      expect(loaded.office, isNull);
    });

    test('Should save and load the values', () async {
      final now = Timestamp.now();
      final profile = Profile()
        ..name = 'hoge'
        ..isEnabled = true
        ..level = 2
        ..rate = 2
        ..startAt = now
        ..tags = ['a', 'b']
        ..scores = {'second': 2}
        ..address = Address(postCode: '0000')
        ..histories = [Address(postCode: '1111')]
        ..files = [_file('a')]
        ..office = Address(postCode: '2222');
      await documentAccessor.save(profile);

      final loaded = await documentAccessor.load<Profile>(
        Profile(id: profile.id),
      );
      expect(loaded!.name, 'hoge');
      expect(loaded.isEnabled, isTrue);
      expect(loaded.level, 2);
      expect(loaded.rate, 2.0);
      expect(loaded.startAt, now);
      expect(loaded.tags, ['a', 'b']);
      expect(loaded.scores, {'second': 2});
      expect(loaded.address.postCode, '0000');
      expect(loaded.address.country, isNull);
      expect(loaded.histories.single.postCode, '1111');
      expect(loaded.files.single, isSameFile(profile.files.single));
      expect(loaded.office!.postCode, '2222');
    });

    test('Should write null into the model of isWriteNotNull: false', () async {
      final profile = Profile()..office = Address(postCode: '2222');
      await documentAccessor.save(profile);
      await documentAccessor.save(profile..office = null);
      final data = await loadRaw(profile);
      expect(data!.containsKey('office'), isTrue);
      expect(data['office'], isNull);
    });
  });

  test('Should save and load models', () async {
    final owner = Owner()
      ..name = 'owner'
      ..address = Address(postCode: '0000', country: 'japan')
      ..medals = [Medal(name: 'gold'), Medal(name: 'silver')];
    await documentAccessor.save(owner);

    final loaded = await documentAccessor.load<Owner>(Owner(id: owner.id));
    expect(loaded!.name, 'owner');
    expect(loaded.address!.postCode, '0000');
    expect(loaded.address!.country, 'japan');
    expect(loaded.medals!.map((d) => d.name), ['gold', 'silver']);
  });

  test('Should save and load maps', () async {
    final sample = MapSample()
      ..strMap = {'a': 'tanaka', 'b': 'hanako'}
      ..intMap = {'a': 0, 'b': 1}
      ..doubleMap = {'a': 1.02, 'b': 0.14}
      ..boolMap = {'a': true, 'b': false}
      ..listStrMap = [
        {'a': 'tanaka'},
        {'b': 'hanako', 'c': 'shohei'},
      ];
    await documentAccessor.save(sample);
    final loaded = await documentAccessor.load<MapSample>(
      MapSample(id: sample.id),
    );
    expect(loaded!.strMap, sample.strMap);
    expect(loaded.intMap, sample.intMap);
    expect(loaded.doubleMap, sample.doubleMap);
    expect(loaded.boolMap, sample.boolMap);
    expect(loaded.listStrMap, sample.listStrMap);

    await documentAccessor.update(
      sample
        ..strMap = {}
        ..listStrMap = [],
    );
    final cleared = await documentAccessor.load<MapSample>(
      MapSample(id: sample.id),
    );
    expect(cleared!.strMap, isEmpty);
    expect(cleared.intMap, sample.intMap);
    expect(cleared.listStrMap, isEmpty);
  });

  test('Should save and load lists', () async {
    final sample = ListSample()
      ..strList = ['a', 'b']
      ..intList = [0, 1]
      ..doubleList = [0, 0.1]
      ..boolList = [true, false]
      ..filesA = [_file('a1'), _file('a2')]
      ..filesB = [_file('b1')];
    Future<ListSample> load() async =>
        (await documentAccessor.load<ListSample>(ListSample(id: sample.id)))!;

    await documentAccessor.save(sample);
    final loaded = await load();
    expect(loaded.strList, sample.strList);
    expect(loaded.intList, sample.intList);
    expect(loaded.doubleList, sample.doubleList);
    expect(loaded.boolList, sample.boolList);
    expect(loaded.filesA, sample.filesA!.map(isSameFile));
    expect(loaded.filesB, sample.filesB!.map(isSameFile));

    // The deleted file is removed from the list.
    sample.filesA!.first.deleted();
    await documentAccessor.save(
      sample
        ..strList = []
        ..filesB = [],
    );
    final updated = await load();
    expect(updated.strList, isEmpty);
    expect(updated.filesA!.map((d) => d.name), ['a2']);
    expect(updated.filesB, isEmpty);

    // Only filesA is `isWriteNotNull: false`.
    await documentAccessor.save(
      sample
        ..filesA = null
        ..filesB = null,
    );
    final cleared = await load();
    expect(cleared.filesA, isNull);
    expect(cleared.filesB, isEmpty);
  });

  test('Should save and load nested collections', () async {
    final date = DateTime(2020, 1, 2, 3, 4, 5);
    final sample = NestedSample(collectionRef: createCollection())
      ..doubles = {'a': 1, 'b': 1.5}
      ..listMap = {
        'a': [1, 2],
        'b': [],
      }
      ..mapMap = {
        'a': {'b': 1, 'c': null},
      }
      ..listMapList = [
        {
          'a': ['b'],
        },
      ]
      ..tags = {'a', 'b'}
      ..date = date
      ..dates = {
        'a': [date],
      }
      ..name = 'name';
    await documentAccessor.save(sample);
    NestedSample create() =>
        NestedSample(id: sample.id, collectionRef: sample.collectionRef);
    final loaded = await documentAccessor.load<NestedSample>(create());
    expect(loaded!.doubles, sample.doubles);
    expect(loaded.listMap, sample.listMap);
    expect(loaded.mapMap, sample.mapMap);
    expect(loaded.listMapList, sample.listMapList);
    expect(loaded.tags, sample.tags);
    expect(loaded.date, date);
    expect(loaded.dates, sample.dates);
    expect(loaded.name, 'name');

    // Integers which are written by other clients
    await documentAccessor.updateRaw(<String, dynamic>{
      'doubles': {'a': 1},
      'name': FieldValue.delete(),
    }, sample.reference);
    final updated = await documentAccessor.load<NestedSample>(create());
    expect(updated!.doubles, {'a': 1.0});
    expect(() => updated.name, throwsA(isA<Error>()));
  });

  test('Should write null if isWriteNotNull is false', () async {
    final sample = ModelSample();
    await documentAccessor.save(sample);
    final data = await loadRaw(sample);
    for (final key in ModelSampleKey.values) {
      expect(data!.containsKey(key.value), isTrue, reason: key.value);
      expect(data[key.value], isNull, reason: key.value);
    }
  });

  test('Should save 0', () async {
    final point = Point()
      ..pointInt = 0
      ..pointDouble = 0;
    await documentAccessor.save(point);
    final loaded = await documentAccessor.load<Point>(Point(id: point.id));
    expect(loaded!.pointInt, 0);
    expect(loaded.pointDouble, 0.0);
  });

  test('Should convert between int and double', () async {
    final point = Point();
    await documentAccessor.saveRaw(
      <String, dynamic>{'pointInt': 1.5, 'pointDouble': 2},
      point.reference,
    );
    final loaded = await documentAccessor.load<Point>(Point(id: point.id));
    expect(loaded!.pointInt, 1);
    expect(loaded.pointDouble, 2.0);
  });
}
