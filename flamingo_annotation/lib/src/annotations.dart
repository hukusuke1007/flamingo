/// The field whose value can be written in Firestore as it is, such as
/// [String], [num], [bool], [List], [Map], `Timestamp` and `Increment`.
///
/// ```dart
/// @Field()
/// String? name;
/// ```
class Field {
  /// Creates the annotation. Null is not written by default.
  const Field({this.isWriteNotNull = true});

  /// Whether to write the value only if it is not null.
  ///
  /// If this is false, null is also written.
  final bool isWriteNotNull;
}

/// The field of `StorageFile` or `List<StorageFile>`, which is the information
/// of the files in Cloud Storage.
///
/// ```dart
/// @StorageField(folderName: 'image')
/// StorageFile? file;
/// ```
class StorageField {
  /// Creates the annotation. Null is not written by default, and the field name
  /// is used for [folderName].
  const StorageField({
    this.isWriteNotNull = true,
    this.folderName,
    this.isSetNull = true,
  });

  /// Whether to write the value only if it is not null.
  ///
  /// If this is false, null is also written according to [isSetNull].
  final bool isWriteNotNull;

  /// The field name in Firestore, which is also returned by `value` of the
  /// generated key. It can be used as the folder name in Cloud Storage.
  ///
  /// The name of the annotated field is used if this is null.
  final String? folderName;

  /// How to write null and the file which was deleted.
  ///
  /// Null is written if this is true. Otherwise the field is deleted by
  /// `FieldValue.delete()`.
  final bool isSetNull;
}

/// The field of `Model` or `List` of `Model`, which is written as a map or a
/// list of maps.
///
/// ```dart
/// @ModelField()
/// Address? address;
/// ```
class ModelField {
  /// Creates the annotation. Null is not written by default.
  const ModelField({
    this.isWriteNotNull = true,
  });

  /// Whether to write the value only if it is not null.
  ///
  /// If this is false, null is also written.
  final bool isWriteNotNull;
}

/// The field of `Collection` or `Counter`, which is a sub collection of the
/// document.
///
/// The value is not written. Only the key is generated, which is used as the
/// collection name.
///
/// ```dart
/// User({super.id}) {
///   items = Collection(this, UserKey.items.value);
/// }
///
/// @SubCollection()
/// late Collection<Item> items;
/// ```
class SubCollection {
  /// Creates the annotation.
  const SubCollection();
}
