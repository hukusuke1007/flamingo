import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart' as annotation;
import 'package:source_gen/source_gen.dart';

class FieldValueGenerator extends Generator {
  const FieldValueGenerator();

  static const _annotationPackage = 'flamingo_annotation';
  static const _fieldChecker = TypeChecker.typeNamed(
    annotation.Field,
    inPackage: _annotationPackage,
  );
  static const _modelFieldChecker = TypeChecker.typeNamed(
    annotation.ModelField,
    inPackage: _annotationPackage,
  );
  static const _storageFieldChecker = TypeChecker.typeNamed(
    annotation.StorageField,
    inPackage: _annotationPackage,
  );
  static const _subCollectionChecker = TypeChecker.typeNamed(
    annotation.SubCollection,
    inPackage: _annotationPackage,
  );

  /// The classes which can be converted by the generated code.
  static const _flamingoClassChecker = TypeChecker.any([
    TypeChecker.typeNamedLiterally('Document', inPackage: 'flamingo'),
    TypeChecker.typeNamedLiterally('Model', inPackage: 'flamingo'),
  ]);

  @override
  Future<String> generate(LibraryReader library, BuildStep buildStep) async {
    final values = StringBuffer();
    final hasPart = _hasPart(library.element);
    for (final element in library.classes) {
      final fields = _AnnotatedFields(
        fields: element.annotatedWith(_fieldChecker),
        models: element.annotatedWith(_modelFieldChecker),
        storages: element.annotatedWith(_storageFieldChecker),
        subCollections: element.annotatedWith(_subCollectionChecker),
      );
      // A class without annotated fields is generated only if the library uses
      // the generated file. Otherwise build_runner warns that the part directive
      // is missing in every file which has a class.
      if (fields.all.isNotEmpty ||
          (hasPart && _flamingoClassChecker.isAssignableFrom(element))) {
        values.writeln(await _code(element, fields, buildStep.resolver));
      }
    }
    return values.toString();
  }

  bool _hasPart(LibraryElement library) =>
      library.firstFragment.partIncludes.any((part) {
        final uri = part.uri;
        return uri is DirectiveUriWithRelativeUriString &&
            uri.relativeUriString.endsWith('.flamingo.dart');
      });

  Future<String> _code(
    ClassElement class$,
    _AnnotatedFields fields,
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
  String _keyEnum(ClassElement class$, List<_AnnotatedField> fields) {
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
          ${fields.map((f) => "case $enumName.${f.name}: return '${f.name}';").join('\n')}
        }
      }
    }
    ''';
  }

  /// The value for the field which can't be null when there is no data.
  ///
  /// It is the initial value of the field such as `bool isValue = false;`. The
  /// current value is kept if the field is initialized by the constructor, or if
  /// the initial value can't be used outside of the class.
  /// Returns null if the field can be null.
  Future<String?> _defaultValue(_AnnotatedField f, Resolver resolver) async {
    if (f.type is DynamicType ||
        f.type.nullabilitySuffix == NullabilitySuffix.question) {
      return null;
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
    return 'doc.${f.name}';
  }

  /// For save
  String _fieldForSave(_AnnotatedField f) {
    if (f.isIncrement) {
      return "Helper.writeIncrement(data, doc.${f.name}, '${f.name}');";
    }
    final method = f.isWriteNotNull ? 'writeNotNull' : 'write';
    return "Helper.$method(data, '${f.name}', doc.${f.name});";
  }

  String _modelFieldForSave(_AnnotatedField f) {
    final method = f.type.isDartCoreList ? 'writeModelList' : 'writeModel';
    final suffix = f.isWriteNotNull ? 'NotNull' : '';
    return "Helper.$method$suffix(data, '${f.name}', doc.${f.name});";
  }

  String _storageFieldForSave(_AnnotatedField f) {
    final method = f.type.isDartCoreList ? 'writeStorageList' : 'writeStorage';
    final suffix = f.isWriteNotNull ? 'NotNull' : '';
    final isSetNull = f.annotation.read('isSetNull').boolValue;
    return "Helper.$method$suffix(data, '${f.folderName}', doc.${f.name}, "
        'isSetNull: $isSetNull);';
  }

  /// For load
  String _fieldForLoad(_AnnotatedField f, String? defaultValue) {
    final type = f.type;
    final key = "'${f.name}'";
    final orDefault = _orDefault(defaultValue);
    if (f.isIncrement) {
      final valueType = f.typeArguments.first.getDisplayString();
      return 'doc.${f.name} = '
          'Helper.valueFromIncrement<$valueType>(data, $key);';
    }
    if (type.isDartCoreList) {
      final valueType = f.typeArguments.first;
      if (valueType.isDartCoreMap) {
        return 'doc.${f.name} = Helper.valueMapListFromKey'
            '<${_mapTypes(valueType)}>(data, $key)$orDefault;';
      }
      return 'doc.${f.name} = Helper.valueListFromKey'
          '<${valueType.getDisplayString()}>(data, $key)$orDefault;';
    }
    if (type.isDartCoreMap) {
      return 'doc.${f.name} = Helper.valueMapFromKey'
          '<${_mapTypes(type)}>(data, $key)$orDefault;';
    }
    final value =
        'doc.${f.name} = Helper.valueFromKey'
        '<${type.getDisplayString()}>(data, $key, defaultValue: $defaultValue);';
    if (type.element?.name == 'Timestamp') {
      return '''
      if (data[$key] is Map) {
        doc.${f.name} = Helper.timestampFromMap(data, $key)$orDefault;
      } else {
        $value
      }
      ''';
    }
    return value;
  }

  String _modelFieldForLoad(_AnnotatedField f, String? defaultValue) {
    final local = '${f.name}Value';
    if (f.type.isDartCoreList) {
      final modelType = f.typeArguments.first.element!.name;
      return '''
      final $local = Helper.valueMapListFromKey<String, dynamic>(data, '${f.name}');
      if ($local != null) {
        doc.${f.name} = $local.map((d) => $modelType(values: d)).toList();
      } else {
        doc.${f.name} = $defaultValue;
      }
      ''';
    }
    return '''
    final $local = Helper.valueMapFromKey<String, dynamic>(data, '${f.name}');
    if ($local != null) {
      doc.${f.name} = ${f.type.element!.name}(values: $local);
    } else {
      doc.${f.name} = $defaultValue;
    }
    ''';
  }

  String _storageFieldForLoad(_AnnotatedField f, String? defaultValue) {
    final method = f.type.isDartCoreList ? 'storageFiles' : 'storageFile';
    return "doc.${f.name} = Helper.$method(data, '${f.folderName}')"
        '${_orDefault(defaultValue)};';
  }

  String _orDefault(String? defaultValue) =>
      defaultValue != null ? ' ?? $defaultValue' : '';

  String _mapTypes(DartType type) => (type as InterfaceType).typeArguments
      .map((type) => type.getDisplayString())
      .join(', ');
}

class _AnnotatedFields {
  const _AnnotatedFields({
    required this.fields,
    required this.models,
    required this.storages,
    required this.subCollections,
  });

  final List<_AnnotatedField> fields;
  final List<_AnnotatedField> models;
  final List<_AnnotatedField> storages;
  final List<_AnnotatedField> subCollections;

  List<_AnnotatedField> get all => [
    ...fields,
    ...models,
    ...storages,
    ...subCollections,
  ];
}

class _AnnotatedField {
  const _AnnotatedField(this.element, this.annotation);

  final FieldElement element;
  final ConstantReader annotation;

  String get name => element.name!;

  DartType get type => element.type;

  List<DartType> get typeArguments => (type as InterfaceType).typeArguments;

  bool get isIncrement => type.element?.name == 'Increment';

  bool get isWriteNotNull => annotation.read('isWriteNotNull').boolValue;

  /// For StorageField
  String get folderName {
    final folderName = annotation.read('folderName');
    return folderName.isNull ? name : folderName.stringValue;
  }
}

extension on ClassElement {
  List<_AnnotatedField> annotatedWith(TypeChecker checker) => [
    for (final field in fields)
      if (checker.firstAnnotationOf(field) case final annotation?)
        _AnnotatedField(field, ConstantReader(annotation)),
  ];
}

/// Finds the members which are accessed without the class name, such as
/// `static const _defaultName = '';`.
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
    if (!isQualified && node.element?.enclosingElement is InterfaceElement) {
      isFound = true;
    }
  }
}
