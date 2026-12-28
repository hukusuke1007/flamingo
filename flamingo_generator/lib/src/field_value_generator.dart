import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'annotated_field.dart';
import 'constructor_fields.dart';
import 'copy_with_code.dart';

class FieldValueGenerator extends Generator {
  const FieldValueGenerator({this.isCopyWithGenerated = true});

  final bool isCopyWithGenerated;

  @override
  Future<String> generate(LibraryReader library, BuildStep buildStep) async {
    final values = StringBuffer();
    final hasPart = hasGeneratedPart(library.element);
    for (final element in library.classes) {
      final fields = AnnotatedFields.of(element);
      // A class without annotated fields is generated only if the library uses
      // the generated file. Otherwise build_runner warns that the part directive
      // is missing in every file which has a class.
      if (fields.all.isNotEmpty ||
          (hasPart && flamingoClassChecker.isAssignableFrom(element))) {
        values.writeln(await _code(element, fields, buildStep.resolver));
        if (isCopyWithGenerated) {
          values.writeln(await copyWithCode(element, buildStep.resolver));
        }
      }
    }
    return values.toString();
  }

  Future<String> _code(
    ClassElement class$,
    AnnotatedFields fields,
    Resolver resolver,
  ) async {
    final loads = StringBuffer();
    for (final f in fields.fields) {
      loads.writeln(_fieldForLoad(f, await _defaultValue(f, resolver)));
    }
    for (final f in fields.models) {
      loads.writeln(_modelFieldForLoad(f, await _defaultValue(f, resolver)));
    }
    for (final f in fields.storages) {
      loads.writeln(_storageFieldForLoad(f, await _defaultValue(f, resolver)));
    }

    // The type arguments are written explicitly if the class is generic.
    final type = class$.library.typeSystem
        .instantiateInterfaceToBounds(
          element: class$,
          nullabilitySuffix: NullabilitySuffix.none,
        )
        .getDisplayString();

    return '''
    ${_keyEnum(class$, fields.all)}

    /// For save data
    Map<String, dynamic> _\$toData($type doc) {
      final data = <String, dynamic>{};
      ${fields.fields.map(_fieldForSave).join('\n')}
      ${fields.models.map(_modelFieldForSave).join('\n')}
      ${fields.storages.map(_storageFieldForSave).join('\n')}

      return data;
    }

    /// For load data
    void _\$fromData($type doc, Map<String, dynamic> data) {
      $loads
    }
    ''';
  }

  /// An enum without values can't be compiled.
  String _keyEnum(ClassElement class$, List<AnnotatedField> fields) {
    if (fields.isEmpty) {
      return '';
    }
    final enumName = '${class$.name}Key';
    return '''
    /// Field value key
    enum $enumName {
      ${fields.map((f) => '${f.name},').join('\n')}
    }

    extension ${enumName}Extension on $enumName {
      String get value {
        switch (this) {
          ${fields.map((f) => "case $enumName.${f.name}: return '${f.key}';").join('\n')}
        }
      }
    }
    ''';
  }

  /// The value of the field when there is no data.
  ///
  /// It is null if the field can be null. Otherwise it is the initial value of
  /// the field such as `bool isValue = false;`.
  /// Returns null to keep the current value, if the field is initialized by the
  /// constructor, or if the initial value can't be used outside of the class.
  Future<String?> _defaultValue(AnnotatedField f, Resolver resolver) async {
    if (f.isNullable) {
      return 'null';
    }
    final node = await resolver.astNodeFor(
      f.element.firstFragment,
      resolve: true,
    );
    if (node is VariableDeclaration && node.initializer != null) {
      final finder = _ClassMemberFinder();
      node.initializer!.accept(finder);
      if (!finder.isFound) {
        return node.initializer!.toSource();
      }
    }
    return null;
  }

  /// For save
  String _fieldForSave(AnnotatedField f) {
    if (f.isIncrement) {
      return "Helper.writeIncrement(data, doc.${f.name}, '${f.name}');";
    }
    final method = f.isWriteNotNull ? 'writeNotNull' : 'write';
    return "Helper.$method(data, '${f.name}', doc.${f.name});";
  }

  String _modelFieldForSave(AnnotatedField f) {
    final method = f.type.isDartCoreList ? 'writeModelList' : 'writeModel';
    final suffix = f.isWriteNotNull ? 'NotNull' : '';
    return "Helper.$method$suffix(data, '${f.name}', doc.${f.name});";
  }

  String _storageFieldForSave(AnnotatedField f) {
    final method = f.type.isDartCoreList ? 'writeStorageList' : 'writeStorage';
    final suffix = f.isWriteNotNull ? 'NotNull' : '';
    final isSetNull = f.annotation.read('isSetNull').boolValue;
    return "Helper.$method$suffix(data, '${f.key}', doc.${f.name}, "
        'isSetNull: $isSetNull);';
  }

  /// For load
  String _fieldForLoad(AnnotatedField f, String? defaultValue) {
    final type = f.type;
    final key = "'${f.key}'";
    if (f.isIncrement) {
      final valueType = f.typeArguments.first.getDisplayString();
      return 'doc.${f.name} = '
          'Helper.valueFromIncrement<$valueType>(data, $key);';
    }
    if (_isNested(type)) {
      final value = _convert(type, 'data[$key]', isNotNull: true);
      return defaultValue != null
          ? 'doc.${f.name} = data[$key] != null ? $value : $defaultValue;'
          : 'if (data[$key] != null) { doc.${f.name} = $value; }';
    }
    if (type.isDartCoreList || type.isDartCoreSet || type.isDartCoreIterable) {
      final valueType = f.typeArguments.first;
      final list = valueType.isDartCoreMap
          ? 'Helper.valueMapListFromKey<${_mapTypes(valueType)}>(data, $key)'
          : 'Helper.valueListFromKey<${valueType.getDisplayString()}>'
                '(data, $key)';
      final value = type.isDartCoreSet ? '$list?.toSet()' : list;
      return _assign(f, value, defaultValue);
    }
    if (type.isDartCoreMap) {
      final value = 'Helper.valueMapFromKey<${_mapTypes(type)}>(data, $key)';
      return _assign(f, value, defaultValue);
    }
    if (defaultValue == null) {
      final nullableType = '${type.getDisplayString()}?';
      return _assign(
        f,
        type.element?.name == 'Timestamp'
            ? 'data[$key] is Map ? Helper.timestampFromMap(data, $key) : '
                  '${_valueFromKey(nullableType, key, 'null')}'
            : _valueFromKey(nullableType, key, 'null'),
        null,
      );
    }
    final value =
        'doc.${f.name} = '
        '${_valueFromKey(type.getDisplayString(), key, defaultValue)};';
    if (type.element?.name == 'Timestamp') {
      return '''
      if (data[$key] is Map) {
        ${_assign(f, 'Helper.timestampFromMap(data, $key)', defaultValue)}
      } else {
        $value
      }
      ''';
    }
    return value;
  }

  String _modelFieldForLoad(AnnotatedField f, String? defaultValue) {
    final local = '${f.name}Value';
    final isList = f.type.isDartCoreList;
    final modelType = (isList ? f.typeArguments.first : f.type).element!.name;
    final method = isList ? 'valueMapListFromKey' : 'valueMapFromKey';
    final value = isList
        ? '$local.map((d) => $modelType(values: d)).toList()'
        : '$modelType(values: $local)';
    final orDefault = defaultValue != null
        ? 'else { doc.${f.name} = $defaultValue; }'
        : '';
    return '''
    final $local = Helper.$method<String, dynamic>(data, '${f.key}');
    if ($local != null) {
      doc.${f.name} = $value;
    } $orDefault
    ''';
  }

  String _storageFieldForLoad(AnnotatedField f, String? defaultValue) {
    final method = f.type.isDartCoreList ? 'storageFiles' : 'storageFile';
    return _assign(f, "Helper.$method(data, '${f.key}')", defaultValue);
  }

  String _valueFromKey(String type, String key, String defaultValue) =>
      'Helper.valueFromKey<$type>(data, $key, defaultValue: $defaultValue)';

  /// Assigns [value] which is null when there is no data.
  String _assign(AnnotatedField f, String value, String? defaultValue) =>
      switch (defaultValue) {
        null => "if (data['${f.key}'] != null) { doc.${f.name} = ($value)!; }",
        'null' => 'doc.${f.name} = $value;',
        _ => 'doc.${f.name} = $value ?? $defaultValue;',
      };

  String _mapTypes(DartType type) => (type as InterfaceType).typeArguments
      .map((type) => type.getDisplayString())
      .join(', ');

  /// Whether the elements of [type] can't be converted by Helper, such as
  /// `Map<String, List<int>>`.
  bool _isNested(DartType type) {
    if (!isCollection(type)) {
      return false;
    }
    final element = (type as InterfaceType).typeArguments.last;
    // Helper supports `List<Map<K, V>>`.
    final isMapInList = !type.isDartCoreMap && element.isDartCoreMap;
    return isMapInList
        ? _isNested(element)
        : isCollection(element) && !_isRaw(element);
  }

  /// The type of the collection which is returned by Firestore.
  bool _isRaw(DartType type) => const {
    'List<dynamic>',
    'Iterable<dynamic>',
    'Map<String, dynamic>',
  }.contains(type.getDisplayString().replaceAll('?', ''));

  /// The code to convert [value], which is dynamic, to [type].
  String _convert(
    DartType type,
    String value, {
    bool isNotNull = false,
    int depth = 0,
  }) {
    final isNullable =
        !isNotNull && type.nullabilitySuffix == NullabilitySuffix.question;
    if (isCollection(type)) {
      final [...keyTypes, elementType] = (type as InterfaceType).typeArguments;
      final element = _convert(
        elementType,
        type.isDartCoreMap ? 'e$depth.value' : 'e$depth',
        depth: depth + 1,
      );
      // The syntax of Dart 3 can't be used. See [copyWithCode].
      final code = switch (keyTypes) {
        [final keyType] =>
          '{for (final e$depth in ($value as Map<dynamic, dynamic>).entries) '
              'e$depth.key as ${keyType.getDisplayString()}: $element}',
        _ when type.isDartCoreSet =>
          '{for (final dynamic e$depth in $value as List<dynamic>) $element}',
        _ =>
          '[for (final dynamic e$depth in $value as List<dynamic>) $element]',
      };
      return isNullable ? '$value == null ? null : $code' : code;
    }
    final suffix = isNullable ? '?' : '';
    return switch (type.element?.name) {
      _ when type.isDartCoreInt => '($value as num$suffix)$suffix.toInt()',
      _ when type.isDartCoreDouble =>
        '($value as num$suffix)$suffix.toDouble()',
      'DateTime' => '($value as Timestamp$suffix)$suffix.toDate()',
      _ => '$value as ${type.getDisplayString()}',
    };
  }
}

/// Finds the members which are accessed without the class name, such as
/// `static const _defaultName = '';`, and the parameters of the primary
/// constructor.
class _ClassMemberFinder extends RecursiveAstVisitor<void> {
  bool isFound = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final isQualified = switch (node.parent) {
      PrefixedIdentifier(:final identifier) => identical(identifier, node),
      PropertyAccess(:final propertyName) => identical(propertyName, node),
      MethodInvocation(:final methodName, :final realTarget) =>
        identical(methodName, node) && realTarget != null,
      ConstructorName() => true,
      _ => false,
    };
    if (isConstructorParameter(node) ||
        !isQualified && node.element?.enclosingElement is InterfaceElement) {
      isFound = true;
    }
  }
}
