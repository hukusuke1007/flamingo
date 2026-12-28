import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:flamingo_generator/flamingo_generator.dart';
import 'package:logging/logging.dart';
import 'package:test/test.dart';

/// The declarations which the generator refers to by name.
const _flamingo = '''
class Document<T> {}
class Model {}
class StorageFile {}
class Timestamp {
  Timestamp();
  Timestamp.now();
}
class Increment<T extends num> {}
class Collection<T> {}
class Counter {}
class CollectionReference<T> {}
''';

const _imports = '''
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';
''';

class _Result {
  const _Result(this.output, this.warnings);

  /// The generated code without line breaks and indents. Null if not generated.
  final String? output;
  final List<String> warnings;
}

/// [others] are other files. The key is the name in lib.
Future<_Result> _generate(
  String body, {
  bool hasPart = true,
  Map<String, String> others = const {},
  String import = '',
}) async {
  final readerWriter = TestReaderWriter(rootPackage: 'a');
  await readerWriter.testing.loadIsolateSources();
  final warnings = <String>[];
  await testBuilder(
    fieldValueBuilder(BuilderOptions.empty),
    {
      'flamingo|lib/flamingo.dart': _flamingo,
      for (final MapEntry(:key, :value) in others.entries) 'a|lib/$key': value,
      'a|lib/user.dart':
          '$_imports$import\n'
          '${hasPart ? "part 'user.flamingo.dart';\n" : ''}$body',
    },
    generateFor: {'a|lib/user.dart'},
    rootPackage: 'a',
    readerWriter: readerWriter,
    flattenOutput: true,
    onLog: (log) {
      if (log.level >= Level.WARNING) {
        warnings.add(log.message);
      }
    },
  );
  final id = AssetId('a', 'lib/user.flamingo.dart');
  final output = readerWriter.testing.exists(id)
      ? readerWriter.testing.readString(id).replaceAll(RegExp(r'\s+'), ' ')
      : null;
  return _Result(output, warnings);
}

/// Matches the generated code without depending on how it is formatted.
Matcher _containsCode(String code) => predicate<String?>(
  (output) => output != null && _normalize(output).contains(_normalize(code)),
  'contains the code "$code"',
);

String _normalize(String code) => code
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(',)', ')')
    .replaceAll(',}', '}')
    .replaceAll(',]', ']');

void main() {
  group('Key', () {
    test('Should generate the keys of all annotated fields', () async {
      final result = await _generate('''
class User extends Document<User> {
  @Field()
  String? name;
  @ModelField()
  Model? address;
  @StorageField(folderName: 'image')
  StorageFile? file;
  @SubCollection()
  Collection<User>? friends;
  String? notAnnotated;
}
''');
      expect(
        result.output,
        _containsCode('enum UserKey { name, address, file, friends }'),
      );
      expect(
        result.output,
        _containsCode("case UserKey.file: return 'image';"),
      );
      expect(result.output, isNot(_containsCode('default:')));
      expect(result.output, isNot(_containsCode('notAnnotated')));
      expect(result.warnings, isEmpty);
    });

    test('Should not generate an empty enum', () async {
      final result = await _generate('class User extends Document<User> {}');
      expect(result.output, _containsCode(r'_$toData(User doc)'));
      expect(result.output, _containsCode(r'_$fromData(User doc,'));
      expect(result.output, isNot(_containsCode('enum')));
    });
  });

  group('Field', () {
    test('Should use null as the default value of the nullable field', () async {
      final result = await _generate('''
class User extends Document<User> {
  @Field()
  String? name;
  @Field(isWriteNotNull: false)
  int? count = 0;
  @Field()
  Timestamp? editAt;
}
''');
      expect(
        result.output,
        allOf(
          _containsCode("Helper.writeNotNull(data, 'name', doc.name);"),
          _containsCode("Helper.write(data, 'count', doc.count);"),
          _containsCode(
            "Helper.valueFromKey<String?>( data, 'name', defaultValue: null, );",
          ),
          _containsCode(
            "doc.count = Helper.valueFromKey<int?>(data, 'count', defaultValue: null);",
          ),
          _containsCode(
            "doc.editAt = Helper.timestampFromMap(data, 'editAt');",
          ),
        ),
      );
    });

    // https://github.com/hukusuke1007/flamingo/issues/34
    test(
      'Should use the initial value for the field which cannot be null',
      () async {
        final result = await _generate('''
class User extends Document<User> {
  User({this.level = 1});
  @Field()
  bool isEnabled = false;
  @Field()
  String name = 'no name';
  @Field()
  Timestamp editAt = Timestamp();
  @Field()
  List<String> tags = [];
  @Field()
  Map<String, int> scores = {'a': 1};
  @Field()
  int level;
}
''');
        expect(
          result.output,
          allOf(
            _containsCode(
              "Helper.valueFromKey<bool>( data, 'isEnabled', defaultValue: false, );",
            ),
            _containsCode("defaultValue: 'no name'"),
            _containsCode(
              "Helper.timestampFromMap(data, 'editAt') ?? Timestamp();",
            ),
            _containsCode(
              "Helper.valueListFromKey<String>(data, 'tags') ?? [];",
            ),
            _containsCode(
              "Helper.valueMapFromKey<String, int>(data, 'scores') ?? {'a': 1};",
            ),
            _containsCode(
              "if (data['level'] != null) { doc.level = (Helper.valueFromKey<int?>(data, 'level', defaultValue: null))!; }",
            ),
          ),
        );
      },
    );

    test(
      'Should keep the current value if the initial value is not accessible',
      () async {
        final result = await _generate('''
const defaultLevel = 1;
class Defaults {
  static const rate = 0.5;
}
class User extends Document<User> {
  static const _defaultName = 'no name';
  static List<String> _createTags() => [];
  @Field()
  String name = _defaultName;
  @Field()
  List<String> tags = _createTags();
  @Field()
  int level = defaultLevel;
  @Field()
  double rate = Defaults.rate;
  @Field()
  Timestamp editAt = Timestamp.now();
}
''');
        expect(
          result.output,
          allOf(
            _containsCode(
              "if (data['name'] != null) { doc.name = (Helper.valueFromKey<String?>(data, 'name', defaultValue: null))!; }",
            ),
            _containsCode(
              "if (data['tags'] != null) { doc.tags = (Helper.valueListFromKey<String>(data, 'tags'))!; }",
            ),
            _containsCode('defaultValue: defaultLevel'),
            _containsCode('defaultValue: Defaults.rate'),
            _containsCode('defaultValue: Timestamp.now()'),
          ),
        );
      },
    );

    test('Should keep the type arguments of List, Map and Increment', () async {
      final result = await _generate('''
class User extends Document<User> {
  @Field()
  List<double>? doubles;
  @Field()
  List<Map<String, String>>? maps;
  @Field()
  Increment<double> score = Increment<double>();
}
''');
      expect(
        result.output,
        allOf(
          _containsCode("Helper.valueListFromKey<double>(data, 'doubles');"),
          _containsCode(
            "Helper.valueMapListFromKey<String, String>( data, 'maps', );",
          ),
          _containsCode("Helper.writeIncrement(data, doc.score, 'score');"),
          _containsCode("Helper.valueFromIncrement<double>(data, 'score');"),
        ),
      );
    });
  });

  group('Nested collection', () {
    test('Should convert each element', () async {
      final result = await _generate('''
class User extends Document<User> {
  @Field()
  Map<String, List<int>>? lists;
  @Field()
  Map<String, Map<String, double?>> maps = {};
  @Field()
  late Map<String, List<DateTime>> dates;
}
''');
      expect(
        result.output,
        allOf(
          _containsCode(
            "doc.lists = data['lists'] != null ? {for (final MapEntry(key: k0, value: e0) in (data['lists'] as Map<dynamic, dynamic>).entries) k0 as String: [for (final dynamic e1 in e0 as List<dynamic>) (e1 as num).toInt()]} : null;",
          ),
          _containsCode('k1 as String: (e1 as num?)?.toDouble()} } : {};'),
          _containsCode("if (data['dates'] != null) { doc.dates = {"),
          _containsCode('(e1 as Timestamp).toDate()'),
        ),
      );
    });

    test('Should not convert the types of Firestore', () async {
      final result = await _generate('''
class User extends Document<User> {
  @Field()
  Map<String, List<dynamic>>? lists;
  @Field()
  Map<String, Map<String, dynamic>>? maps;
  @Field()
  Set<String> tags = {};
}
''');
      expect(
        result.output,
        allOf(
          _containsCode(
            "Helper.valueMapFromKey<String, List<dynamic>>(data, 'lists');",
          ),
          _containsCode(
            "Helper.valueMapFromKey<String, Map<String, dynamic>>(data, 'maps');",
          ),
          _containsCode(
            "Helper.valueListFromKey<String>(data, 'tags')?.toSet() ?? {};",
          ),
        ),
      );
    });
  });

  test('Should not read the current value of the late field', () async {
    final result = await _generate('''
class Address extends Model {
  Address({Map<String, dynamic>? values});
}
class User extends Document<User> {
  @Field()
  late String name;
  @Field()
  late Timestamp editAt;
  @ModelField()
  late Address address;
  @StorageField()
  late StorageFile file;
}
''');
    expect(
      result.output,
      allOf(
        _containsCode("if (data['name'] != null) { doc.name ="),
        _containsCode("if (data['editAt'] != null) { doc.editAt ="),
        _containsCode(
          'if (addressValue != null) { doc.address = Address(values: addressValue); }',
        ),
        _containsCode("if (data['file'] != null) { doc.file ="),
      ),
    );
    final load = result.output!.split('/// For load data').last;
    expect(load, isNot(contains('?? doc.')));
  });

  group('ModelField', () {
    test('Should convert a model and a list of models', () async {
      final result = await _generate('''
class Address extends Model {
  Address({Map<String, dynamic>? values});
}
class User extends Document<User> {
  @ModelField()
  Address? home;
  @ModelField(isWriteNotNull: false)
  List<Address> others = [];
}
''');
      expect(
        result.output,
        allOf(
          _containsCode("Helper.writeModelNotNull(data, 'home', doc.home);"),
          _containsCode("Helper.writeModelList(data, 'others', doc.others);"),
          _containsCode(
            'doc.home = Address(values: homeValue); } else { doc.home = null; }',
          ),
          _containsCode(
            'othersValue.map((d) => Address(values: d)).toList(); } else { doc.others = []; }',
          ),
        ),
      );
    });
  });

  group('StorageField', () {
    test('Should use the folder name', () async {
      final result = await _generate('''
class Post extends Document<Post> {
  @StorageField(folderName: 'image', isSetNull: false)
  StorageFile? file;
  @StorageField(isWriteNotNull: false)
  List<StorageFile> files = [];
}
''');
      expect(
        result.output,
        allOf(
          _containsCode(
            "Helper.writeStorageNotNull(data, 'image', doc.file, isSetNull: false);",
          ),
          _containsCode(
            "Helper.writeStorageList(data, 'files', doc.files, isSetNull: true);",
          ),
          _containsCode("doc.file = Helper.storageFile(data, 'image');"),
          _containsCode(
            "doc.files = Helper.storageFiles(data, 'files') ?? [];",
          ),
        ),
      );
    });
  });

  group('copyWith', () {
    test('Should distinguish null from the omitted argument', () async {
      final result = await _generate('''
class User extends Document<User> {
  User({String? id, CollectionReference<Object>? collectionRef, String? other});
  @Field()
  String? name;
  @Field()
  int level = 1;
  @Field()
  dynamic any;
}
''');
      expect(
        result.output,
        allOf(
          _containsCode('extension UserCopyWithExtension on User {'),
          _containsCode(
            'User Function({String? name, int level, dynamic any}) get copyWith =>',
          ),
          _containsCode(
            'User(id: this.id, collectionRef: this.collectionRef)..copyMetadata(this)',
          ),
          _containsCode(
            '..name = identical(name, Helper.unspecified) ? this.name : name as String?',
          ),
          _containsCode(
            '..level = identical(level, Helper.unspecified) ? this.level : level as int',
          ),
          _containsCode(
            '..any = identical(any, Helper.unspecified) ? Helper.copyValue(this.any) : any;',
          ),
        ),
      );
    });

    test('Should copy the mutable values', () async {
      final result = await _generate('''
class Address extends Model {
  Address({Map<String, dynamic>? values});
  @Field()
  List<String> tags = [];
}
class User extends Document<User> {
  @Field()
  Map<String, List<int>>? lists;
  @Field()
  Map<String, dynamic> raw = {};
  @Field()
  Set<String> tags = {};
  @Field()
  Increment<int> point = Increment<int>();
  @ModelField()
  Address? home;
  @ModelField()
  List<Address> others = [];
  @StorageField()
  StorageFile? file;
}
''');
      expect(
        result.output,
        allOf([
          _containsCode('Address()..tags ='),
          _containsCode(
            'switch (this.lists) { final v0? => {for (final MapEntry(key: k0, value: e0) in v0.entries) k0: [...e0]}, null => null }',
          ),
          _containsCode(
            '{for (final MapEntry(key: k0, value: e0) in this.raw.entries) k0: Helper.copyValue(e0)}',
          ),
          _containsCode('? {...this.tags} :'),
          _containsCode('? this.point.copy() :'),
          _containsCode(
            'switch (this.home) { final v0? => AddressCopyWithExtension(v0).copyWith(), null => null }',
          ),
          _containsCode(
            '[for (final e0 in this.others) AddressCopyWithExtension(e0).copyWith()]',
          ),
          _containsCode('final v0? => v0.copy()'),
        ]),
      );
    });

    test('Should copy the fields without the annotation', () async {
      final result = await _generate('''
class User extends Document<User> {
  User() {
    friends = Collection<User>();
    counter = Counter();
  }
  static int count = 0;
  final int constant = 1;
  bool isSelected = false;
  List<String> _cache = [];
  late String unknown;
  String get label => '';
  set label(String value) {}
  @SubCollection()
  late Collection<User> friends;
  @SubCollection()
  late Counter counter;
}
''');
      expect(
        result.output,
        _containsCode(
          'User Function() get copyWith => () => User()..copyMetadata(this) '
          '..isSelected = this.isSelected .._cache = [...this._cache] '
          '..counter.setCount(this.counter.count);',
        ),
      );
    });

    test('Should copy the inherited fields', () async {
      final result = await _generate('''
mixin Named {
  @Field()
  String? name;
}
abstract class Base<T, V> extends Document<T> with Named {
  @Field()
  List<V> values = [];
}
class User extends Base<User, int> {
  @Field()
  String? note;
}
''');
      expect(
        result.output,
        allOf(
          _containsCode(
            'User Function({String? note, List<int> values, String? name}) get copyWith',
          ),
          isNot(_containsCode('BaseCopyWithExtension')),
        ),
      );
    });

    test('Should give the fields to the required parameters', () async {
      final result = await _generate('''
class User extends Document<User> {
  User(this.level, {required this.name, required String documentPath, String? id});
  @Field()
  int level;
  @Field()
  String name;
}
''');
      expect(
        result.output,
        _containsCode(
          'User(this.level, name: this.name, documentPath: this.documentPath)..copyMetadata',
        ),
      );
    });

    test('Should not be generated if it can not be compiled', () async {
      for (final body in [
        'class User extends Document<User> { User(String name); }',
        'class User extends Document<User> { User.named(); }',
        'abstract class User extends Document<User> {}',
        'class User<T> extends Document<T> {}',
        'class User { @Field() String? name; }',
      ]) {
        final result = await _generate(body);
        expect(result.output, _containsCode(r'_$toData(User'), reason: body);
        expect(result.output, isNot(contains('copyWith')), reason: body);
        expect(result.warnings, isEmpty);
      }
    });

    group('Model in another file', () {
      const address =
          '''
$_imports
part 'address.flamingo.dart';
class Address extends Model {
  Address({Map<String, dynamic>? values});
  @Field()
  String? country;
}
''';

      Future<String?> generate(
        String import, {
        String model = address,
      }) async {
        final result = await _generate(
          'class User extends Document<User> { @ModelField() Address? home; }',
          others: {
            'address.dart': model,
            'models.dart': "export 'address.dart';",
            'only.dart': "export 'address.dart' show Address;",
          },
          import: import,
        );
        return result.output;
      }

      test('Should be copied', () async {
        for (final import in [
          "import 'address.dart';",
          "import 'models.dart';",
          "import 'address.dart' show Address, AddressCopyWithExtension;",
        ]) {
          expect(
            await generate(import),
            _containsCode('AddressCopyWithExtension(v0).copyWith()'),
            reason: import,
          );
        }
      });

      test('Should not be referred to if it is not visible', () async {
        for (final import in [
          "import 'address.dart' show Address;",
          "import 'address.dart' hide AddressCopyWithExtension;",
          "import 'only.dart';",
        ]) {
          expect(
            await generate(import),
            isNot(contains('CopyWithExtension')),
            reason: import,
          );
        }
      });

      test('Should not be referred to if it is not generated', () async {
        expect(
          await generate(
            "import 'address.dart';",
            model: address.replaceFirst("part 'address.flamingo.dart';", ''),
          ),
          isNot(contains('CopyWithExtension')),
        );
      });
    });
  });

  // https://github.com/hukusuke1007/flamingo/issues/38
  group('Target', () {
    test('Should ignore the file which does not use flamingo', () async {
      final result = await _generate(
        'class ProjectEditorScreen {}',
        hasPart: false,
      );
      expect(result.output, isNull);
      expect(result.warnings, isEmpty);
    });

    test('Should ignore the base class without annotated fields', () async {
      final result = await _generate(
        'class BaseDocument<T> extends Document<T> {}',
        hasPart: false,
      );
      expect(result.output, isNull);
      expect(result.warnings, isEmpty);
    });

    test('Should ignore other classes in the file', () async {
      final result = await _generate('''
class User extends Document<User> {
  @Field()
  String? name;
}
class UserFormatter {}
''');
      expect(result.output, isNot(_containsCode('UserFormatter')));
    });

    test('Should write the type arguments of the generic class', () async {
      final result = await _generate('''
class Base<T> extends Document<T> {
  @Field()
  String? name;
}
''');
      expect(result.output, _containsCode(r'_$toData(Base<dynamic> doc)'));
      expect(result.output, _containsCode(r'_$fromData(Base<dynamic> doc,'));
      expect(result.output, _containsCode('enum BaseKey { name }'));
    });

    test('Should warn if the part directive is missing', () async {
      final result = await _generate(
        '''
class User extends Document<User> {
  @Field()
  String? name;
}
''',
        hasPart: false,
      );
      expect(result.output, isNull);
      expect(result.warnings.single, contains("part 'user.flamingo.dart';"));
    });
  });
}
