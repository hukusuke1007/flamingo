import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:flamingo_generator/flamingo_generator.dart';
import 'package:logging/logging.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';

/// The declarations which the generator refers to by name.
const _flamingo = '''
class Document<T> {
  Document({
    String? id,
    String? documentPath,
    String? collectionPath,
    CollectionReference<Object>? collectionRef,
    Map<String, dynamic>? values,
  });
  String get id => '';
  String get documentPath => '';
  String get collectionPath => '';
  CollectionReference<Object> get collectionRef => CollectionReference();
}
class Model {
  Model({Map<String, dynamic>? values});
}
class Helper {
  static const Object unspecified = Object();
}
class StorageFile {}
class Timestamp {
  Timestamp();
  Timestamp.now();
}
class Increment<T extends num> {}
class Collection<T> {}
class Counter { Counter([Object? parent, String? name, int? shards]); }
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
  String flamingo = _flamingo,
  Map<String, dynamic> options = const {},
  String? languageVersion,
}) async {
  final readerWriter = TestReaderWriter(rootPackage: 'a');
  await readerWriter.testing.loadIsolateSources();
  final warnings = <String>[];
  await testBuilder(
    fieldValueBuilder(BuilderOptions(options)),
    {
      'flamingo|lib/flamingo.dart': flamingo,
      for (final MapEntry(:key, :value) in others.entries) 'a|lib/$key': value,
      'a|lib/user.dart':
          '${languageVersion != null ? '// @dart=$languageVersion\n' : ''}'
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

/// Matches the output which has the reason instead of `copyWith` of User.
final Matcher _hasNoCopyWith = allOf(
  contains('// copyWith of User is not generated because '),
  isNot(contains('UserCopyWithExtension on User')),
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

    test(
      'Should not use the parameter of the primary constructor',
      () async {
        final result = await _generate(
          r'''
class User({String? userId}) extends Document<User> {
  @Field()
  String title = userId ?? 'none';
  final String owner = 'user/$userId';
}
''',
          languageVersion: '3.14',
        );
        expect(result.output, _containsCode("if (data['title'] != null) {"));
        expect(result.output, isNot(contains('userId')));
        expect(result.output, _hasNoCopyWith);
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
            "doc.lists = data['lists'] != null ? {for (final e0 in (data['lists'] as Map<dynamic, dynamic>).entries) e0.key as String: [for (final dynamic e1 in e0.value as List<dynamic>) (e1 as num).toInt()]} : null;",
          ),
          _containsCode(
            'e1.key as String: (e1.value as num?)?.toDouble()} } : {};',
          ),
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
            'Helper.copyNullable(this.lists, (v0) => {for (final e0 in v0.entries) e0.key: [...e0.value]})',
          ),
          _containsCode(
            '{for (final e0 in this.raw.entries) e0.key: Helper.copyValue(e0.value)}',
          ),
          _containsCode('? {...this.tags} :'),
          _containsCode('? this.point.copy() :'),
          _containsCode(
            'Helper.copyNullable(this.home, (v0) => AddressCopyWithExtension(v0).copyWith())',
          ),
          _containsCode(
            '[for (final e0 in this.others) AddressCopyWithExtension(e0).copyWith()]',
          ),
          _containsCode('Helper.copyNullable(this.file, (v0) => v0.copy())'),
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

    test('Should not replace the sub collections of the copy', () async {
      final result = await _generate('''
class User extends Document<User> {
  Collection<User>? friends;
  Counter? counter;
}
''');
      expect(
        result.output,
        _containsCode(
          '=> User()..copyMetadata(this) '
          '..counter?.setCount(this.counter?.count ?? 0);',
        ),
      );
    });

    // They can refer to the owner, so copying them can be endless.
    test('Should share the models without the annotation', () async {
      final result = await _generate('''
class Tree extends Model {
  @ModelField()
  List<Tree> children = [];
  Tree? parent;
}
''');
      expect(
        result.output,
        allOf(
          _containsCode(
            '[for (final e0 in this.children) TreeCopyWithExtension(e0).copyWith()]',
          ),
          _containsCode('..parent = this.parent;'),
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

    test('Should give the reference which the constructor accepts', () async {
      for (final (parameters, arguments) in [
        ('super.id', 'id: this.id'),
        (
          'super.id, super.collectionPath',
          'id: this.id, collectionPath: this.collectionPath',
        ),
        (
          'super.id, super.collectionPath, super.collectionRef',
          'id: this.id, collectionRef: this.collectionRef',
        ),
        ('super.id, super.documentPath', 'id: this.id'),
        ('required super.documentPath', 'documentPath: this.documentPath'),
        // The types are different from those of the document.
        ('super.id, CollectionReference<int>? collectionRef', 'id: this.id'),
        ('int? id', ''),
      ]) {
        final result = await _generate(
          'class User extends Document<User> { User({$parameters}); }',
        );
        expect(
          result.output,
          _containsCode('=> User($arguments)..copyMetadata(this)'),
          reason: parameters,
        );
      }
    });

    test('Should take over the final fields', () async {
      final result = await _generate('''
class User extends Document<User> {
  User({this.isAdmin = false, this.labels = const [], this.level = 1});
  final bool isAdmin;
  final List<String> labels;
  int level;
}
''');
      expect(
        result.output,
        _containsCode(
          'User(isAdmin: this.isAdmin, labels: [...this.labels]) '
          '..copyMetadata(this)..level = this.level;',
        ),
      );
    });

    test('Should give the value to the super parameter', () async {
      final result = await _generate('''
abstract class Base extends Model {
  Base({required this.level});
  int level;
}
class User extends Base {
  User({required super.level});
}
''');
      expect(
        result.output,
        _containsCode('=> User(level: this.level)..level = this.level;'),
      );
    });

    test('Should not be generated if it can not be compiled', () async {
      for (final body in [
        'class User extends Document<User> { User(String name); }',
        'class User extends Document<User> { User.named(); }',
        '''
class User extends Document<User> {
  factory User() => _instance;
  User._();
  static final _instance = User._();
}''',
        // The type of the parameter is different from that of the field.
        '''
class User extends Document<User> {
  User({required String this.name});
  String? name;
}''',
        'abstract class User extends Document<User> {}',
        'class User<T> extends Document<T> {}',
        'class User { @Field() String? name; }',
      ]) {
        final result = await _generate(body);
        expect(result.output, _containsCode(r'_$toData(User'), reason: body);
        expect(result.output, _hasNoCopyWith, reason: body);
        expect(result.warnings, isEmpty);
      }
    });

    test('Should not be generated if a final field is lost', () async {
      const base = r'''
abstract class Base<T> extends Document<T> {
  Base({super.id, super.values, required this.kind, String? note})
    : note = '$note!';
  final String kind;
  final String note;
}''';
      for (final (body, isGenerated) in [
        ('User({bool isA = false}) : _isA = isA; final bool _isA;', false),
        ('User({super.id}) : isNew = id == null; final bool isNew;', false),
        ('User({super.values}) : raw = values; final Object? raw;', false),
        (
          r'User({super.id, String user = ""}) : path = "a/$user", '
              r'super(collectionPath: "a/$user/b"); final String path;',
          false,
        ),
        (
          'User({this.name}) : upper = name?.toUpperCase(); '
              'String? name; final String? upper;',
          false,
        ),
        (
          'User({required this.name}) : upper = name.toUpperCase(); '
              '@Field() String name; final String upper;',
          false,
        ),
        (
          'User({String? raw}) : this._(raw: raw ?? ""); '
              'User._({required this.raw}); final String raw;',
          false,
        ),
        (
          'User({required super.id}) : isNew = id == null; final bool isNew;',
          false,
        ),
        (
          'User({required this.count}) : first = count; '
              'int count; final int first;',
          false,
        ),
        (
          'User({this._secret}) : length = _secret?.length; '
              'String? _secret; final int? length;',
          false,
        ),
        // They are not changed by the copy.
        (
          r'User({required String super.id}) : key = "user/$id"; '
              'final String key;',
          true,
        ),
        (
          'User({this.name = ""}) : upper = name.toUpperCase(); '
              'final String name; final String upper;',
          true,
        ),
        ('User({super.id, super.values}) : kind = 1; final int kind;', true),
        (
          'User({this.kind = 1}); User.guest() : kind = 2; final int kind;',
          true,
        ),
        (
          'User() : kind = 1; User.guest() : this(); final int kind;',
          true,
        ),
        ('User(); User.guest(); final int kind = 1;', true),
      ]) {
        final result = await _generate(
          'class User extends Document<User> { $body }',
        );
        expect(
          result.output,
          isGenerated
              ? contains('UserCopyWithExtension on User')
              : allOf(_hasNoCopyWith, contains('the final field ')),
          reason: body,
        );
      }
      for (final (constructor, isGenerated) in [
        ('User({super.id, super.values}) : super(kind: "user");', true),
        (r'User({super.id}) : super(kind: "user/$id");', false),
        ('User({super.id, super.note}) : super(kind: "user");', false),
      ]) {
        final result = await _generate(
          '$base class User extends Base<User> { $constructor }',
        );
        expect(
          result.output,
          isGenerated
              ? contains('UserCopyWithExtension on User')
              : _hasNoCopyWith,
          reason: constructor,
        );
      }
      for (final (constructor, isGenerated) in [
        ('User({super.id}) : super(kind: "user");', true),
        ('User({super.id, super.note}) : super(kind: "user");', false),
      ]) {
        final result = await _generate(
          '$base mixin M {} class Mixed<T> = Base<T> with M; '
          'class User extends Mixed<User> { $constructor }',
        );
        expect(
          result.output,
          isGenerated
              ? contains('UserCopyWithExtension on User')
              : _hasNoCopyWith,
          reason: 'Mixed: $constructor',
        );
      }
    });

    test('Should not be generated if another constructor sets a different '
        'value', () async {
      for (final body in [
        'User() : kind = 1; User.guest() : kind = 2; final int kind;',
        '''
User() : this._(1);
User.guest() : this._(2);
User._(this.kind);
final int kind;''',
        '''
User() : kind = 1;
User._(this.kind);
factory User.guest() => User._(2);
final int kind;''',
      ]) {
        final result = await _generate(
          'class User extends Document<User> { $body }',
        );
        expect(
          result.output,
          allOf(_hasNoCopyWith, contains('another constructor')),
          reason: body,
        );
      }
    });

    test('Should not be generated if the setting of Counter is lost', () async {
      for (final (constructor, isGenerated) in [
        ('User() { counter = Counter(this, "counter", 3); }', true),
        ('User({int n = 3}) { counter = Counter(this, "counter", n); }', false),
      ]) {
        final result = await _generate(
          'class User extends Document<User> { $constructor '
          '@SubCollection() late Counter counter; }',
        );
        expect(
          result.output,
          isGenerated
              ? _containsCode('..counter.setCount(')
              : allOf(_hasNoCopyWith, contains('counter depends on')),
          reason: constructor,
        );
      }
    });

    test(
      'Should not be generated if the constructor assigns late final',
      () async {
        for (final (constructor, isGenerated) in [
          ('User({super.values});', true),
          ('User({required this.code});', false),
          ('User() { code = "a"; }', false),
          ('User({String? code}) { this.code = code ?? ""; }', false),
          ('User() { this..code = "a"; }', false),
          ('User() { _init(); } void _init() { code = "a"; }', false),
          ('User() { this.init(); } void init() { code = "a"; }', false),
          ('User() { "a".trim(); }', true),
        ]) {
          final result = await _generate(
            'class User extends Document<User> { $constructor '
            '@Field() late final String code; }',
          );
          expect(
            result.output,
            isGenerated
                ? _containsCode('..code = identical(')
                : allOf(_hasNoCopyWith, contains('late final field code')),
            reason: constructor,
          );
        }
      },
    );

    test('Should not be generated if the file has its own one', () async {
      for (final extension in [
        'extension UserX on User { User copyWith() => User(); }',
        'extension UserX on User { User Function() get copyWith => User.new; }',
        'extension UserCopyWithExtension on User {}',
        'extension UserX<T extends User> on T { T copyWith() => this; }',
      ]) {
        final result = await _generate(
          'class User extends Document<User> {} $extension',
        );
        expect(
          result.output,
          isNot(contains('CopyWithExtension')),
          reason: extension,
        );
      }
      final result = await _generate(
        'class User extends Document<User> {} '
        'extension UserX on User { void copy() {} }',
      );
      expect(result.output, _containsCode('extension UserCopyWithExtension'));
    });

    test('Should not be generated by the option', () async {
      final result = await _generate(
        'class User extends Document<User> {}',
        options: {'copy_with': false},
      );
      expect(result.output, _containsCode(r'_$toData(User'));
      expect(result.output, isNot(contains('copyWith')));
    });

    test('Should not be generated for the old version of flamingo', () async {
      final result = await _generate(
        'class User extends Document<User> {}',
        flamingo: _flamingo.replaceFirst(
          'static const Object unspecified',
          '//',
        ),
      );
      expect(result.output, _containsCode(r'_$toData(User'));
      expect(result.output, _hasNoCopyWith);
      expect(result.output, contains('it requires flamingo 5.0.0'));
    });

    // The generated code uses the language version of the app.
    test('Should not use the syntax of Dart 3', () async {
      final result = await _generate('''
class Address extends Model {}
class User extends Document<User> {
  @Field()
  Map<String, List<int>>? lists;
  @Field()
  Map<String, Map<String, double?>> maps = {};
  @ModelField()
  Map<String, Address>? homes;
  @ModelField()
  List<Address>? others;
}
''');
      expect(result.output, isNot(contains('MapEntry(')));
      expect(result.output, isNot(contains('=> switch')));
      expect(result.output, isNot(contains('? switch')));
      expect(
        parseString(
          content: result.output!,
          featureSet: FeatureSet.fromEnableFlags2(
            sdkLanguageVersion: Version(2, 18, 0),
            flags: const [],
          ),
          throwIfDiagnostics: false,
        ).errors,
        isEmpty,
      );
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
        Map<String, String> others = const {},
      }) async {
        final result = await _generate(
          'class User extends Document<User> { @ModelField() Address? home; }',
          others: {
            'address.dart': model,
            'models.dart': "export 'address.dart';",
            'only.dart': "export 'address.dart' show Address;",
            ...others,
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
            _hasNoCopyWith,
            reason: import,
          );
        }
      });

      test('Should not be ambiguous', () async {
        final other = address.replaceFirst('address.', 'other.');
        for (final (import, isGenerated) in [
          ("import 'address.dart'; import 'other.dart' hide Address;", false),
          (
            "import 'address.dart'; "
                "import 'other.dart' hide Address, AddressCopyWithExtension;",
            true,
          ),
          ("import 'address.dart'; import 'models.dart';", true),
        ]) {
          expect(
            await generate(import, others: {'other.dart': other}),
            isGenerated
                ? contains('AddressCopyWithExtension(v0)')
                : _hasNoCopyWith,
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
