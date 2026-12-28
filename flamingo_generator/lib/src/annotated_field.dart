import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart' as annotation;
import 'package:source_gen/source_gen.dart';

const _annotationPackage = 'flamingo_annotation';
const _fieldChecker = TypeChecker.typeNamed(
  annotation.Field,
  inPackage: _annotationPackage,
);
const _modelFieldChecker = TypeChecker.typeNamed(
  annotation.ModelField,
  inPackage: _annotationPackage,
);
const _storageFieldChecker = TypeChecker.typeNamed(
  annotation.StorageField,
  inPackage: _annotationPackage,
);
const _subCollectionChecker = TypeChecker.typeNamed(
  annotation.SubCollection,
  inPackage: _annotationPackage,
);

const documentChecker = TypeChecker.typeNamedLiterally(
  'Document',
  inPackage: 'flamingo',
);
const modelChecker = TypeChecker.typeNamedLiterally(
  'Model',
  inPackage: 'flamingo',
);

/// The classes which can be converted by the generated code.
const flamingoClassChecker = TypeChecker.any([documentChecker, modelChecker]);

/// Whether [library] uses the generated file.
bool hasGeneratedPart(LibraryElement library) =>
    library.firstFragment.partIncludes.any((part) {
      final uri = part.uri;
      return uri is DirectiveUriWithRelativeUriString &&
          uri.relativeUriString.endsWith('.flamingo.dart');
    });

bool isCollection(DartType type) =>
    type.isDartCoreList ||
    type.isDartCoreSet ||
    type.isDartCoreIterable ||
    type.isDartCoreMap;

class AnnotatedFields {
  AnnotatedFields.of(InterfaceElement class$)
    : fields = class$._annotatedWith(_fieldChecker),
      models = class$._annotatedWith(_modelFieldChecker),
      storages = class$._annotatedWith(_storageFieldChecker),
      subCollections = class$._annotatedWith(_subCollectionChecker);

  final List<AnnotatedField> fields;
  final List<AnnotatedField> models;
  final List<AnnotatedField> storages;
  final List<AnnotatedField> subCollections;

  List<AnnotatedField> get all => [
    ...fields,
    ...models,
    ...storages,
    ...subCollections,
  ];
}

class AnnotatedField {
  const AnnotatedField(this.element, this.annotation);

  final FieldElement element;
  final ConstantReader annotation;

  String get name => element.name!;

  DartType get type => element.type;

  List<DartType> get typeArguments => (type as InterfaceType).typeArguments;

  bool get isIncrement => type.element?.name == 'Increment';

  bool get isWriteNotNull => annotation.read('isWriteNotNull').boolValue;

  bool get isNullable =>
      type is DynamicType ||
      type.nullabilitySuffix == NullabilitySuffix.question;

  /// The key in Firestore. `folderName` is used for StorageField if specified.
  String get key {
    final folderName = annotation.peek('folderName');
    return folderName != null && !folderName.isNull
        ? folderName.stringValue
        : name;
  }
}

extension on InterfaceElement {
  List<AnnotatedField> _annotatedWith(TypeChecker checker) => [
    for (final field in fields)
      if (checker.firstAnnotationOf(field) case final annotation?)
        AnnotatedField(field, ConstantReader(annotation)),
  ];
}
