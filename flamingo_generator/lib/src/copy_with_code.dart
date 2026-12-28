import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'annotated_field.dart';
import 'constructor_fields.dart';

/// The classes of flamingo which have `copy()`.
const _copyableChecker = TypeChecker.any([
  TypeChecker.typeNamedLiterally('Increment', inPackage: 'flamingo'),
  TypeChecker.typeNamedLiterally('StorageFile', inPackage: 'flamingo'),
]);
const _counterChecker = TypeChecker.typeNamedLiterally(
  'Counter',
  inPackage: 'flamingo',
);
const _collectionChecker = TypeChecker.typeNamedLiterally(
  'Collection',
  inPackage: 'flamingo',
);

/// Returns the extension which has `copyWith` of [class$].
///
/// Returns the comment about the reason if the generated code can't create or
/// copy it.
///
/// The generated code must not use the syntax of Dart 3, because the language
/// version of the app can be older than that of this package.
Future<String> copyWithCode(ClassElement class$, Resolver resolver) async {
  final reason = _isSupported(class$.library)
      ? await _reasonNotCopyable(class$, resolver)
      : 'it requires flamingo 5.0.0 or later';
  if (reason != null) {
    return '// copyWith of ${class$.name} is not generated because $reason.';
  }
  final fields = _ClassField.of(class$);
  final parameters = fields.where((f) => f.isParameter);
  final types = parameters.map((f) => '${f.type.getDisplayString()} ${f.name}');
  final defaults = parameters.map(
    (f) => 'Object? ${f.name} = Helper.unspecified',
  );
  final arguments = _ConstructorArguments.of(class$, fields).values;
  return '''
  extension ${_extensionName(class$)} on ${class$.name} {
    /// Returns the copy with the specified values. Null can be specified to clear
    /// the value.
    ///
    /// The lists, the sets, the maps and the models of the annotated fields are
    /// also copied, so changing them in the copy does not affect the original.
    ${class$.name} Function(${_named(types)}) get copyWith =>
        (${_named(defaults)}) =>
            ${class$.name}(${arguments.join(', ')})
              ${documentChecker.isAssignableFrom(class$) ? '..copyMetadata(this)' : ''}
              ${fields.map(_assignment).join('\n')};
  }
  ''';
}

/// Whether [library] uses the version of flamingo which `copyWith` requires.
bool _isSupported(LibraryElement library) {
  final helper = library.firstFragment.scope.lookup('Helper').getter;
  return helper is ClassElement && helper.getField('unspecified') != null;
}

String _named(Iterable<String> parameters) =>
    parameters.isEmpty ? '' : '{${parameters.join(', ')}}';

String _extensionName(InterfaceElement class$) =>
    '${class$.name}CopyWithExtension';

String _assignment(_ClassField f) {
  final name = f.name;
  if (f.isCounter) {
    return f.type.nullabilitySuffix == NullabilitySuffix.question
        ? '..$name?.setCount(this.$name?.count ?? 0)'
        : '..$name.setCount(this.$name.count)';
  }
  if (!f.isAssigned) {
    return '';
  }
  final copy = _copyField(f);
  if (!f.isParameter) {
    return '..$name = $copy';
  }
  final type = f.type.getDisplayString();
  final cast = type == 'dynamic' || type == 'Object?' ? '' : ' as $type';
  return '..$name = identical($name, Helper.unspecified) '
      '? $copy : $name$cast';
}

/// The models without the annotation are not copied, because they can refer to
/// the owner or to other fields.
String _copyField(_ClassField f) =>
    _copy(f.type, 'this.${f.name}', isModelCopied: f.isAnnotated);

/// The code to copy [value]. It is [value] itself if the type is immutable, or
/// if it is unknown how to copy.
String _copy(
  DartType type,
  String value, {
  required bool isModelCopied,
  int depth = 0,
}) {
  if (type.nullabilitySuffix == NullabilitySuffix.question) {
    final local = 'v$depth';
    final copy = _copyNotNull(type, local, isModelCopied, depth);
    return copy == local
        ? value
        : 'Helper.copyNullable($value, ($local) => $copy)';
  }
  return _copyNotNull(type, value, isModelCopied, depth);
}

String _copyNotNull(
  DartType type,
  String value,
  bool isModelCopied,
  int depth,
) {
  if (type is DynamicType) {
    return 'Helper.copyValue($value)';
  }
  if (type.isDartCoreObject) {
    return 'Helper.copyValue($value) as Object';
  }
  if (isCollection(type)) {
    final local = 'e$depth';
    final element = type.isDartCoreMap ? '$local.value' : local;
    final copy = _copy(
      (type as InterfaceType).typeArguments.last,
      element,
      isModelCopied: isModelCopied,
      depth: depth + 1,
    );
    final isSame = copy == element;
    if (type.isDartCoreMap) {
      return isSame
          ? '{...$value}'
          : '{for (final $local in $value.entries) $local.key: $copy}';
    }
    final elements = isSame
        ? '...$value'
        : 'for (final $local in $value) $copy';
    return type.isDartCoreSet ? '{$elements}' : '[$elements]';
  }
  if (_copyableChecker.isExactlyType(type)) {
    return '$value.copy()';
  }
  final class$ = type.element;
  if (isModelCopied &&
      class$ is ClassElement &&
      modelChecker.isAssignableFrom(class$)) {
    // The extension is written explicitly because the model can have its own
    // `copyWith`.
    return '${_extensionName(class$)}($value).copyWith()';
  }
  return value;
}

/// Returns null if `copyWith` of [class$] is generated.
Future<String?> _reasonNotCopyable(
  ClassElement class$,
  Resolver resolver, [
  Set<Element>? visited,
]) async {
  final classes = visited ?? {};
  if (!classes.add(class$)) {
    return null;
  }
  if (!flamingoClassChecker.isAssignableFrom(class$)) {
    return 'it is neither Document nor Model';
  }
  if (class$.isAbstract || class$.typeParameters.isNotEmpty) {
    return 'it is abstract or generic';
  }
  final library = class$.library;
  if (!hasGeneratedPart(library)) {
    return 'the part directive is missing';
  }
  final hasOwn = library.extensions.any(
    (e) =>
        e.name == _extensionName(class$) ||
        _extendedClass(e) == class$ &&
            (e.getMethod('copyWith') != null ||
                e.getGetter('copyWith') != null),
  );
  if (hasOwn && _isSamePackage(library, visited?.first.library ?? library)) {
    return 'the file already has an extension for it';
  }
  final fields = _ClassField.of(class$);
  final arguments = _ConstructorArguments.of(class$, fields);
  final problem =
      arguments.problem ??
      await _finalFieldProblem(class$, fields, arguments, resolver);
  if (problem != null) {
    return problem;
  }
  for (final f in fields.where((f) => f.isAnnotated)) {
    if (!f.isAssigned) {
      return '${f.name} is not accessible';
    }
    if (!_isNameable(f.type, library)) {
      return 'the type of ${f.name} is not imported without a prefix';
    }
    for (final model in _models(f.type)) {
      final reason = await _reasonNotCopyableFrom(
        library,
        model,
        resolver,
        classes,
      );
      if (reason != null) {
        return '${f.name} has ${model.name}, which is not copied because '
            '$reason';
      }
    }
  }
  return null;
}

/// The class of [extension], including `extension on T` of `T extends User`.
Element? _extendedClass(ExtensionElement extension) {
  final type = extension.extendedType;
  return (type is TypeParameterType ? type.bound : type).element;
}

/// Returns why the values of the final fields can't be taken over.
Future<String?> _finalFieldProblem(
  ClassElement class$,
  List<_ClassField> fields,
  _ConstructorArguments arguments,
  Resolver resolver,
) async {
  final targets = fields.where((f) => f.element.isFinal || f.isSubCollection);
  if (targets.isEmpty) {
    return null;
  }
  final unnamedConstructor = class$.unnamedConstructor!;
  final hasOtherConstructor = class$.constructors.any(
    (c) =>
        !c.isFactory &&
        c != unnamedConstructor &&
        c.redirectedConstructor != unnamedConstructor,
  );
  final constructorFields = await ConstructorFields.of(
    unnamedConstructor,
    unknownParameters: arguments.unknownParameters,
    resolver: resolver,
  );
  for (final f in targets) {
    final element = f.element.baseElement;
    if ((f.isFinal || f.isSubCollection) &&
        constructorFields.unknown.contains(element)) {
      return '${f.isFinal ? 'the final field ' : ''}${f.name} depends on a '
          'parameter of the constructor whose value is not kept';
    }
    if (f.isSubCollection) {
      continue;
    }
    if (f.isFinal &&
        hasOtherConstructor &&
        !f.element.hasInitializer &&
        !arguments.finals.contains(f)) {
      return 'another constructor can set a different value to the final field '
          '${f.name}';
    }
    if (f.isAssigned &&
        (constructorFields.assigned.contains(element) ||
            constructorFields.callsMethod)) {
      return 'the late final field ${f.name} is assigned by the constructor, or '
          'by the method which it calls';
    }
  }
  return null;
}

/// Returns null if [library] can use `copyWith` of [model].
Future<String?> _reasonNotCopyableFrom(
  LibraryElement library,
  ClassElement model,
  Resolver resolver,
  Set<Element> visited,
) async {
  final name = _extensionName(model);
  if (!_isVisible(model, library)) {
    return '$name is not imported, or is imported from two or more files';
  }
  // The code of other packages is not generated by this build, so it can be the
  // code of the old version.
  if (!_isSamePackage(library, model.library)) {
    return model.library.extensions.any((e) => e.name == name)
        ? null
        : '$name does not exist';
  }
  return await _reasonNotCopyable(model, resolver, visited);
}

bool _isSamePackage(LibraryElement a, LibraryElement b) =>
    a.uri.pathSegments.first == b.uri.pathSegments.first;

Iterable<ClassElement> _models(DartType type) sync* {
  final element = type.element;
  if (element is ClassElement && modelChecker.isAssignableFrom(element)) {
    yield element;
  }
  if (type is InterfaceType) {
    yield* type.typeArguments.expand(_models);
  }
}

/// Whether the extension of [model] can be used in [library]. The namespace of
/// the analyzer can't be used because the extension is not generated yet.
bool _isVisible(ClassElement model, LibraryElement library) {
  final name = _extensionName(model);
  final visited = <LibraryElement>{};
  // The files which have the class of the same name can have the extension of
  // the same name.
  final providers = <LibraryElement>{};
  bool isShown(List<NamespaceCombinator> combinators) => combinators.every(
    (combinator) => switch (combinator) {
      ShowElementCombinator(:final shownNames) => shownNames.contains(name),
      HideElementCombinator(:final hiddenNames) => !hiddenNames.contains(name),
    },
  );
  void visit(LibraryElement? library) {
    if (library == null || !visited.add(library)) {
      return;
    }
    final class$ = library.getClass(model.name!);
    if (class$ != null && flamingoClassChecker.isAssignableFrom(class$)) {
      providers.add(library);
    }
    for (final export in library.firstFragment.libraryExports) {
      if (isShown(export.combinators)) {
        visit(export.exportedLibrary);
      }
    }
  }

  if (library == model.library) {
    return true;
  }
  if (name.startsWith('_')) {
    return false;
  }
  for (final import in library.firstFragment.libraryImports) {
    if (import.prefix == null && isShown(import.combinators)) {
      visit(import.importedLibrary);
    }
  }
  return providers.length == 1 && providers.single == model.library;
}

/// Whether [type] can be written in [library].
bool _isNameable(DartType type, LibraryElement library) => switch (type) {
  DynamicType() => true,
  InterfaceType(:final element, :final typeArguments) =>
    library.firstFragment.scope.lookup(element.name!).getter == element &&
        typeArguments.every((type) => _isNameable(type, library)),
  RecordType(:final positionalFields, :final namedFields) => [
    ...positionalFields,
    ...namedFields,
  ].every((field) => _isNameable(field.type, library)),
  _ => false,
};

/// The arguments to create the copy by the unnamed constructor.
///
/// The reference is set by `copyMetadata`, but it is also given to the
/// constructor if possible, because the constructor can use it.
class _ConstructorArguments {
  const _ConstructorArguments._(
    this.values,
    this.unknownParameters,
    this.finals,
  ) : problem = null;
  const _ConstructorArguments._problem(String this.problem)
    : values = const [],
      unknownParameters = const {},
      finals = const {};

  factory _ConstructorArguments.of(
    ClassElement class$,
    List<_ClassField> fields,
  ) {
    final constructor = class$.unnamedConstructor;
    if (constructor == null || constructor.isFactory) {
      return const _ConstructorArguments._problem(
        'it does not have the unnamed constructor, or it is a factory',
      );
    }
    final typeSystem = class$.library.typeSystem;
    final parameters = constructor.formalParameters;
    final references = _references(class$, parameters);
    final fieldsByName = {for (final f in fields) f.name: f};
    final values = <String>[];
    final unknownParameters = <String>{};
    final finals = <_ClassField>{};
    var canPassPositional = true;
    for (final p in parameters) {
      final field = fieldsByName[_fieldOf(p)?.name];
      final String value;
      if (references[p.name] case final type?
          when typeSystem.isAssignableTo(type, p.type)) {
        value = 'this.${p.name}';
        // The ID is created automatically if it was null, for example.
        if (!p.isRequired || typeSystem.isNullable(p.type)) {
          unknownParameters.add(p.name!);
        }
      } else if (field != null &&
          field.isAccessible &&
          typeSystem.isAssignableTo(field.type, p.type) &&
          (p.isRequired || (p.isNamed ? field.isFinal : canPassPositional))) {
        if (field.isFinal) {
          finals.add(field);
        } else {
          // It can be changed after the original was created.
          unknownParameters.add(p.name!);
        }
        value = field.isFinal ? _copyField(field) : 'this.${field.name}';
      } else if (p.isRequired) {
        return _ConstructorArguments._problem(
          'it is unknown what to give to the parameter ${p.name} of the '
          'constructor',
        );
      } else {
        canPassPositional = canPassPositional && p.isNamed;
        unknownParameters.add(p.name!);
        continue;
      }
      values.add(p.isNamed ? '${p.name}: $value' : value);
    }
    return _ConstructorArguments._(values, unknownParameters, finals);
  }

  final List<String> values;

  /// The parameters whose values can be different from those which were given to
  /// the constructor of the original.
  final Set<String> unknownParameters;

  /// The final fields whose values are given.
  final Set<_ClassField> finals;

  /// Why the constructor can't be used. It is null if it can be used.
  final String? problem;

  /// The types of the values to be given to the parameters of `Document`.
  ///
  /// Some of them can't be specified together.
  static Map<String, DartType> _references(
    ClassElement class$,
    List<FormalParameterElement> parameters,
  ) {
    final document = class$.allSupertypes
        .where(documentChecker.isExactlyType)
        .firstOrNull;
    if (document == null) {
      return const {};
    }
    final accepted = {for (final p in parameters) p.name};
    final required = {
      for (final p in parameters)
        if (p.isRequired) p.name,
    };
    final Set<String> names;
    if (required.contains('documentPath')) {
      names = {'documentPath'};
    } else if (accepted.contains('collectionRef') &&
        !required.contains('collectionPath')) {
      names = {'id', 'collectionRef'};
    } else {
      names = {'id', 'collectionPath'};
    }
    return {
      for (final getter in document.getters)
        if (names.contains(getter.name)) getter.name!: getter.returnType,
    };
  }

  /// The field which is initialized by [parameter], such as `this.name` and
  /// `super.name`.
  static FieldElement? _fieldOf(FormalParameterElement? parameter) =>
      switch (parameter?.baseElement) {
        FieldFormalParameterElement(:final field) => field,
        SuperFormalParameterElement(:final superConstructorParameter) =>
          _fieldOf(superConstructorParameter),
        _ => null,
      };
}

/// The instance field of the class to be copied, including the inherited one.
class _ClassField {
  const _ClassField._(
    this.element,
    this.type, {
    required this.isAccessible,
    required this.isAnnotated,
    required this.isSubCollection,
  });

  final FieldElement element;
  final DartType type;

  /// Whether the generated code can use this. The private field of the class in
  /// another file can't be used.
  final bool isAccessible;

  /// Whether this has the annotation except SubCollection.
  final bool isAnnotated;

  /// The sub collections refer to the document, so the constructor of the copy
  /// has to create them.
  final bool isSubCollection;

  String get name => element.name!;

  bool get isFinal => element.setter == null;

  /// Counter is created without the count.
  bool get isCounter => isAccessible && _counterChecker.isExactlyType(type);

  /// It is unknown whether the late field without the annotation is initialized.
  bool get isAssigned =>
      isAccessible &&
      !isFinal &&
      !isSubCollection &&
      (isAnnotated || !element.isLate);

  /// The name of the named parameter can't be private.
  bool get isParameter => isAnnotated && !element.isPrivate;

  static List<_ClassField> of(ClassElement class$) {
    final fields = <String, _ClassField>{};
    for (final type in _hierarchy(class$)) {
      final annotated = AnnotatedFields.of(type.element);
      final subCollections = {
        for (final f in annotated.subCollections) f.element,
      };
      final others = {
        for (final f in [
          ...annotated.fields,
          ...annotated.models,
          ...annotated.storages,
        ])
          f.element,
      };
      for (final element in type.element.fields) {
        final getter = type.getters
            .where((g) => g.name == element.name)
            .firstOrNull;
        if (element.isStatic ||
            element.isOriginGetterSetter ||
            element.isAbstract ||
            getter == null) {
          continue;
        }
        final fieldType = getter.returnType;
        fields.putIfAbsent(
          element.name!,
          () => _ClassField._(
            element,
            fieldType,
            isAccessible:
                !element.isPrivate || element.library == class$.library,
            isAnnotated: others.contains(element),
            isSubCollection:
                subCollections.contains(element) ||
                _counterChecker.isExactlyType(fieldType) ||
                _collectionChecker.isExactlyType(fieldType),
          ),
        );
      }
    }
    return fields.values.toList();
  }

  /// [class$] and its superclasses and mixins except those of flamingo.
  static Iterable<InterfaceType> _hierarchy(ClassElement class$) sync* {
    InterfaceType? type = class$.thisType;
    while (type != null && !flamingoClassChecker.isExactlyType(type)) {
      yield type;
      yield* type.mixins.reversed;
      type = type.superclass;
    }
  }
}
