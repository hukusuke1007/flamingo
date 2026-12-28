import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

class _Address extends Model {
  _Address(this.postCode);
  final String postCode;

  @override
  Map<String, dynamic> toData() => <String, dynamic>{'postCode': postCode};
}

class _Empty extends Model {}

StorageFile _file(String name) =>
    StorageFile(name: name, path: 'path/$name', url: 'https://example.com');

void main() {
  test('Should convert Timestamp to DateTime', () {
    final at = DateTime(2020);
    final data = <String, dynamic>{
      'at': Timestamp.fromDate(at),
      'list': <Object?>[Timestamp.fromDate(at)],
    };
    expect(
      Helper.valueFromKey<DateTime?>(data, 'at', defaultValue: null),
      at,
    );
    expect(Helper.valueListFromKey<DateTime>(data, 'list'), [at]);
    expect(
      Helper.valueFromKey<Timestamp?>(data, 'at', defaultValue: null),
      Timestamp.fromDate(at),
    );
  });

  test('Should convert the values of maps between int and double', () {
    final data = <String, dynamic>{
      'map': <Object?, Object?>{'a': 1, 'b': 1.5},
      'list': <Object?>[
        <Object?, Object?>{'a': 1, 'b': 1.5},
      ],
    };
    const doubles = <String, double>{'a': 1, 'b': 1.5};
    expect(Helper.valueMapFromKey<String, double>(data, 'map'), doubles);
    expect(Helper.valueMapListFromKey<String, double>(data, 'list'), [doubles]);
    expect(
      Helper.valueMapFromKey<String, int>(data, 'map'),
      <String, int>{'a': 1, 'b': 1},
    );
    expect(Helper.valueMapFromKey<String, int>(data, 'none'), isNull);
    expect(Helper.valueMapListFromKey<String, int>(data, 'none'), isNull);
  });

  group('valueFromKey', () {
    test('Should return the default value if the value is missing or null', () {
      final data = <String, dynamic>{'null': null};
      expect(Helper.valueFromKey<bool>(data, 'a', defaultValue: false), false);
      expect(Helper.valueFromKey<int>(data, 'null', defaultValue: 1), 1);
      expect(
        Helper.valueFromKey<String?>(data, 'a', defaultValue: null),
        isNull,
      );
    });

    test('Should convert between int and double', () {
      final data = <String, dynamic>{'int': 1, 'double': 1.5};
      expect(
        Helper.valueFromKey<double>(data, 'int', defaultValue: 0),
        isA<double>(),
      );
      expect(
        Helper.valueFromKey<double?>(data, 'int', defaultValue: null),
        isA<double>(),
      );
      expect(Helper.valueFromKey<int>(data, 'double', defaultValue: 0), 1);
      expect(
        Helper.valueFromKey<int?>(data, 'double', defaultValue: null),
        1,
      );
      expect(
        Helper.valueFromKey<num>(data, 'double', defaultValue: 0),
        1.5,
      );
    });
  });

  group('List and Map', () {
    test('valueListFromKey should convert elements', () {
      final data = <String, dynamic>{
        'strings': <dynamic>['a', 'b'],
        'doubles': <dynamic>[1, 1.5],
      };
      expect(Helper.valueListFromKey<String>(data, 'strings'), ['a', 'b']);
      expect(
        Helper.valueListFromKey<double>(data, 'doubles'),
        isA<List<double>>().having((v) => v, 'values', [1.0, 1.5]),
      );
      expect(Helper.valueListFromKey<String>(data, 'none'), isNull);
    });

    test('valueMapFromKey should convert the type', () {
      final data = <String, dynamic>{
        'map': <String, dynamic>{'a': 1},
        'maps': <dynamic>[
          <String, dynamic>{'a': 1},
        ],
      };
      expect(
        Helper.valueMapFromKey<String, int>(data, 'map'),
        isA<Map<String, int>>().having((v) => v['a'], 'a', 1),
      );
      expect(
        Helper.valueMapListFromKey<String, int>(data, 'maps'),
        isA<List<Map<String, int>>>().having((v) => v.first['a'], 'a', 1),
      );
      expect(Helper.valueMapFromKey<String, int>(data, 'none'), isNull);
      expect(Helper.valueMapListFromKey<String, int>(data, 'none'), isNull);
    });
  });

  group('Increment', () {
    test('valueFromIncrement should convert between int and double', () {
      final data = <String, dynamic>{'int': 1, 'double': 1.0};
      expect(
        Helper.valueFromIncrement<double>(data, 'int').value,
        isA<double>(),
      );
      expect(Helper.valueFromIncrement<int>(data, 'double').value, isA<int>());
      expect(Helper.valueFromIncrement<int>(data, 'none').value, isNull);
    });

    test('writeIncrement should write only when it is changed', () {
      final data = <String, dynamic>{};
      Helper.writeIncrement(data, Increment<int>(value: 1), 'none');
      Helper.writeIncrement(data, Increment<int>(incrementValue: 1), 'count');
      Helper.writeIncrement(
        data,
        Increment<double>()..isClearValue = true,
        'score',
      );
      expect(data.keys, ['count', 'score']);
      expect(data['count'], isA<FieldValue>());
      expect(data['score'], isA<double>());
    });
  });

  group('Model', () {
    test('Should write models', () {
      final data = <String, dynamic>{};
      Helper.writeModel(data, 'model', _Address('0000'));
      Helper.writeModel(data, 'empty', _Empty());
      Helper.writeModelList(data, 'models', [_Address('1111')]);
      expect(data, {
        'model': {'postCode': '0000'},
        'empty': <String, dynamic>{},
        'models': [
          {'postCode': '1111'},
        ],
      });
    });

    test('Should write null only by the functions which accept it', () {
      final data = <String, dynamic>{};
      Helper.writeModelNotNull(data, 'a', null);
      Helper.writeModelListNotNull(data, 'b', null);
      Helper.writeNotNull(data, 'c', null);
      expect(data, isEmpty);

      Helper.writeModel(data, 'a', null);
      Helper.writeModelList(data, 'b', null);
      Helper.write(data, 'c', null);
      expect(data, {'a': null, 'b': null, 'c': null});
    });
  });

  group('StorageFile', () {
    test('Should be restored from the written data', () {
      final data = <String, dynamic>{};
      Helper.writeStorage(data, 'file', _file('a'));
      Helper.writeStorageList(data, 'files', [_file('b'), _file('c')]);
      expect(Helper.storageFile(data, 'file')!.name, 'a');
      expect(Helper.storageFile(data, 'file')!.path, 'path/a');
      expect(
        Helper.storageFiles(data, 'files')!.map((d) => d.name),
        ['b', 'c'],
      );
      expect(Helper.storageFile(data, 'none'), isNull);
      expect(Helper.storageFiles(data, 'none'), isNull);
    });

    test('Should remove deleted files', () {
      final data = <String, dynamic>{};
      Helper.writeStorage(data, 'null', _file('a')..deleted());
      Helper.writeStorage(
        data,
        'field',
        _file('a')..deleted(),
        isSetNull: false,
      );
      Helper.writeStorageList(data, 'files', [_file('b')..deleted()]);
      expect(data.containsKey('null'), isTrue);
      expect(data['null'], isNull);
      expect(data['field'], isA<FieldValue>());
      expect(data['files'], isEmpty);
    });
  });

  group('Timestamp', () {
    test('timestampFromMap should support the map of Cloud Functions', () {
      final data = <String, dynamic>{
        'at': <String, dynamic>{'_seconds': 10, '_nanoseconds': 20},
        'timestamp': Timestamp(10, 20),
      };
      expect(Helper.timestampFromMap(data, 'at'), Timestamp(10, 20));
      expect(Helper.timestampFromMap(data, 'timestamp'), isNull);
      expect(Helper.timestampFromMap(data, 'none'), isNull);
    });
  });

  test('copyValue should copy maps and lists in the value', () {
    final value = <String, dynamic>{
      'list': <dynamic>[
        1,
        <String, dynamic>{'key': 'value'},
      ],
      'at': Timestamp(1, 2),
      'null': null,
    };
    final copy = Helper.copyValue(value) as Map<String, dynamic>;
    expect(copy, value);
    final list = copy['list'] as List<dynamic>;
    (list.last as Map<String, dynamic>)['key'] = 'changed';
    list.add(2);
    expect(value['list'], [
      1,
      {'key': 'value'},
    ]);
  });

  test('randomString should have the specified length', () {
    expect(Helper.randomString(), hasLength(10));
    expect(Helper.randomString(length: 20), hasLength(20));
  });
}
