import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'annotated_field.dart';

/// The classes of flamingo which have `copy()`.
const _copyableChecker = TypeChecker.any([
  TypeChecker.typeNamedLiterally('Increment', inPackage: 'flamingo'),
  TypeChecker.typeNamedLiterally('StorageFile', inPackage: 'flamingo'),
]);
const _counterChecker = TypeChecker.typeNamedLiterally(
  'Counter',
  inPackage: 'flamingo',
);

/// Returns the extension which has `copyWith` of [class$].
///
/// Returns the empty string if the generated code can't create or copy it.
String copyWithCode(ClassElement class$) {
  final reason = _reasonNotCopyable(class$);
  if (reason != null) {
    log.info('copyWith of ${class$.name} is not generated because $reason.');
    return '';
  }
  final fields = _CopiedField.of(class$);
  final parameters = fields.where((f) => f.isParameter);
  final types = parameters.map((f) => '${f.type.getDisplayString()} ${f.name}');
  final defaults = parameters.map(
    (f) => 'Object? ${f.name} = Helper.unspecified',
  );
  return '''
  extension ${_extensionName(class$)} on ${class$.name} {
    /// Returns the copy with the specified values. Null can be specified to clear
    /// the value.
    ///
    /// Changing the copy does not affect the original, because the lists, the
    /// maps and the models in it are also copied.
    ${class$.name} Function(${_named(types)}) get copyWith =>
        (${_named(defaults)}) =>
            ${class$.name}(${_constructorArguments(class$)!.join(', ')})
              ${documentChecker.isAssignableFrom(class$) ? '..copyMetadata(this)' : ''}
              ${fields.map(_assignment).join('\n')};
  }
  ''';
}

String _named(Iterable<String> parameters) =>
    parameters.isEmpty ? '' : '{${parameters.join(', ')}}';

String _extensionName(InterfaceElement class$) =>
    '${class$.name}CopyWithExtension';

String _assignment(_CopiedField f) {
  final name = f.name;
  if (f.isCounter) {
    return f.type.nullabilitySuffix == NullabilitySuffix.question
        ? '..$name?.setCount(this.$name?.count ?? 0)'
        : '..$name.setCount(this.$name.count)';
  }
  final copy = _copy(f.type, 'this.$name', f.class$.library);
  if (!f.isParameter) {
    return '..$name = $copy';
  }
  final type = f.type.getDisplayString();
  final cast = type == 'dynamic' || type == 'Object?' ? '' : ' as $type';
  return '..$name = identical($name, Helper.unspecified) '
      '? $copy : $name$cast';
}

/// The code to copy [value]. It is [value] itself if the type is immutable, or
/// if it is unknown how to copy.
String _copy(
  DartType type,
  String value,
  LibraryElement library, [
  int depth = 0,
]) {
  final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final source = isNullable ? 'v$depth' : value;
  final copy = _copyNotNull(type, source, library, depth);
  if (copy == source) {
    return value;
  }
  return isNullable
      ? 'switch ($value) { final $source? => $copy, null => null }'
      : copy;
}

String _copyNotNull(
  DartType type,
  String value,
  LibraryElement library,
  int depth,
) {
  if (type is DynamicType) {
    return 'Helper.copyValue($value)';
  }
  if (type.isDartCoreObject) {
    return 'Helper.copyValue($value) as Object';
  }
  if (isCollection(type)) {
    final element = 'e$depth';
    final copy = _copy(
      (type as InterfaceType).typeArguments.last,
      element,
      library,
      depth + 1,
    );
    if (type.isDartCoreMap) {
      return copy == element
          ? '{...$value}'
          : '{for (final MapEntry(key: k$depth, value: $element) '
                'in $value.entries) k$depth: $copy}';
    }
    final elements = copy == element
        ? '...$value'
        : 'for (final $element in $value) $copy';
    return type.isDartCoreSet ? '{$elements}' : '[$elements]';
  }
  if (_copyableChecker.isExactlyType(type)) {
    return '$value.copy()';
  }
  final class$ = type.element;
  if (class$ is ClassElement &&
      modelChecker.isAssignableFrom(class$) &&
      _reasonNotCopyableFrom(library, class$, {}) == null) {
    // The extension is written explicitly because the model can have its own
    // `copyWith`.
    return '${_extensionName(class$)}($value).copyWith()';
  }
  return value;
}

/// Returns null if `copyWith` of [class$] is generated.
String? _reasonNotCopyable(ClassElement class$, [Set<Element>? visited]) {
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
  if (!hasGeneratedPart(class$.library)) {
    return 'the part directive is missing';
  }
  if (_constructorArguments(class$) == null) {
    return 'the unnamed constructor has required parameters other than fields';
  }
  for (final f in _CopiedField.of(class$).where((f) => f.isAnnotated)) {
    if (!f.isAssignable) {
      return '${f.name} is not accessible';
    }
    if (!_isNameable(f.type, class$.library)) {
      return 'the type of ${f.name} is not imported without a prefix';
    }
    for (final model in _models(f.type)) {
      final reason = _reasonNotCopyableFrom(class$.library, model, classes);
      if (reason != null) {
        return '${f.name} has ${model.name}, which is not copied because '
            '$reason';
      }
    }
  }
  return null;
}

/// Returns null if [library] can use `copyWith` of [model].
String? _reasonNotCopyableFrom(
  LibraryElement library,
  ClassElement model,
  Set<Element> visited,
) {
  final name = _extensionName(model);
  if (!_isVisible(name, model.library, library)) {
    return '$name is not imported';
  }
  // The code of other packages is not generated by this build, so it can be the
  // code of the old version.
  final isSamePackage =
      library.uri.pathSegments.first == model.library.uri.pathSegments.first;
  if (!isSamePackage && !model.library.extensions.any((e) => e.name == name)) {
    return '$name does not exist';
  }
  return _reasonNotCopyable(model, visited);
}

Iterable<ClassElement> _models(DartType type) sync* {
  final element = type.element;
  if (element is ClassElement && modelChecker.isAssignableFrom(element)) {
    yield element;
  }
  if (type is InterfaceType) {
    yield* type.typeArguments.expand(_models);
  }
}

/// Whether [name] of [target] can be used in [library]. The namespace of the
/// analyzer can't be used because [name] is not generated yet.
bool _isVisible(String name, LibraryElement target, LibraryElement library) {
  final visited = <LibraryElement>{};
  bool isShown(List<NamespaceCombinator> combinators) => combinators.every(
    (combinator) => switch (combinator) {
      ShowElementCombinator(:final shownNames) => shownNames.contains(name),
      HideElementCombinator(:final hiddenNames) => !hiddenNames.contains(name),
    },
  );
  bool isExportedFrom(LibraryElement? library) =>
      library != null &&
      (library == target ||
          visited.add(library) &&
              library.firstFragment.libraryExports.any(
                (e) =>
                    isShown(e.combinators) && isExportedFrom(e.exportedLibrary),
              ));
  return library == target ||
      !name.startsWith('_') &&
          library.firstFragment.libraryImports.any(
            (i) =>
                i.prefix == null &&
                isShown(i.combinators) &&
                isExportedFrom(i.importedLibrary),
          );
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

/// Returns null if the generated code can't call the constructor.
///
/// The reference is also set by `copyMetadata`, but [class$] can throw an error
/// or refer to the wrong document if the constructor does not get them.
List<String>? _constructorArguments(ClassElement class$) {
  final constructor = class$.unnamedConstructor;
  if (constructor == null) {
    return null;
  }
  final isDocument = documentChecker.isAssignableFrom(class$);
  final parameters = constructor.formalParameters;
  // They can't be specified together with `id` or `collectionRef`.
  const paths = {'documentPath', 'collectionPath'};
  final isPathRequired = parameters.any(
    (p) => p.isRequired && paths.contains(p.name),
  );
  final arguments = <String>[];
  for (final p in parameters) {
    final isReference =
        isDocument &&
        switch (p.name) {
          'id' => p.type.isDartCoreString,
          'documentPath' ||
          'collectionPath' => p.type.isDartCoreString && p.isRequired,
          'collectionRef' => p.type.element?.name == 'CollectionReference',
          _ => false,
        };
    final field = p is FieldFormalParameterElement ? p.field : null;
    final String value;
    if (isReference && (p.isRequired || p.isNamed && !isPathRequired)) {
      value = 'this.${p.name}';
    } else if (p.isRequired) {
      if (field == null) {
        return null;
      }
      value = 'this.${field.name}';
    } else {
      continue;
    }
    arguments.add(p.isNamed ? '${p.name}: $value' : value);
  }
  return arguments;
}

/// The field which is assigned to the copy, including the inherited one.
class _CopiedField {
  const _CopiedField._(
    this.class$,
    this.element,
    this.type, {
    required this.isAnnotated,
    required this.isCounter,
  });

  /// The class to be copied, which can be a subclass of the class which has
  /// [element].
  final ClassElement class$;
  final FieldElement element;
  final DartType type;

  /// Whether this has the annotation except SubCollection.
  final bool isAnnotated;

  /// Whether this is Counter of SubCollection, which is created by the
  /// constructor without the count.
  final bool isCounter;

  String get name => element.name!;

  bool get isAssignable =>
      element.setter != null &&
      (!element.isPrivate || element.library == class$.library);

  /// The name of the named parameter can't be private.
  bool get isParameter => isAnnotated && !element.isPrivate;

  static List<_CopiedField> of(ClassElement class$) {
    final fields = <String, _CopiedField>{};
    for (final type in _hierarchy(class$)) {
      final annotated = AnnotatedFields.of(type.element);
      final subCollections = {
        for (final f in annotated.subCollections) f.element,
      };
      final others = {
        for (final f in annotated.all)
          if (!subCollections.contains(f.element)) f.element,
      };
      for (final element in type.element.fields) {
        final getter = type.getters.where((g) => g.name == element.name);
        if (element.isStatic ||
            element.isOriginGetterSetter ||
            element.isAbstract ||
            getter.isEmpty) {
          continue;
        }
        final field = _CopiedField._(
          class$,
          element,
          getter.first.returnType,
          isAnnotated: others.contains(element),
          isCounter:
              subCollections.contains(element) &&
              _counterChecker.isExactlyType(element.type),
        );
        // The constructor creates the sub collections. It is unknown whether
        // the late field without the annotation is initialized.
        final isCopied =
            field.isAnnotated ||
            field.isCounter ||
            field.isAssignable &&
                !element.isLate &&
                !subCollections.contains(element);
        if (isCopied) {
          fields.putIfAbsent(field.name, () => field);
        }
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
