import '../../flamingo.dart';
import '../base.dart';

/// The class which corresponds to a document of Firestore.
class Document<T> extends Base implements DocumentType {
  /// Creates the document. The ID is generated automatically by default.
  ///
  /// The reference is decided by [documentPath], [collectionPath],
  /// [collectionRef], [snapshot] and [collectionRootReference] in this order.
  /// The fields are loaded from [snapshot] or [values].
  Document({
    String? id,
    String? documentPath,
    String? collectionPath,
    DocumentSnapshot<Map<String, dynamic>>? snapshot,
    Map<String, dynamic>? values,
    CollectionReference<Map<String, dynamic>>? collectionRef,
  }) : assert(
         id == null || documentPath == null,
         'Can be used only either of \'id\' or \'documentPath\'.',
       ),
       assert(
         documentPath == null || collectionPath == null,
         'Can be used only either of \'documentPath\' or \'collectionPath\'.',
       ),
       assert(
         collectionPath == null || collectionRef == null,
         'Can be used only either of \'collectionPath\' or \'collectionRef\'.',
       ) {
    final collection = collectionPath != null
        ? _firestore.collection(collectionPath)
        : collectionRef;
    final reference = documentPath != null
        ? _firestore.doc(documentPath)
        : collection != null
        ? collection.doc(snapshot?.id ?? id)
        : snapshot?.reference;
    _id = id;
    _reference = reference;

    /// From snapshot
    if (snapshot != null) {
      setSnapshot(snapshot);
      _reference = reference;
    }

    /// From values
    if (values != null) {
      _fromAt(values);
      fromData(values);
    }
  }

  /// Returns the path of the collection, or of the document if [id] is set.
  ///
  /// The name of [T] is used if [collectionPath] is not set. Use
  /// [Document.collectionPath] of the instance if [modelName] is overridden.
  static String path<T extends Document<DocumentType>>({
    String? id,
    String? collectionPath,
  }) {
    if (collectionPath != null) {
      return id != null ? '$collectionPath/$id' : collectionPath;
    } else {
      final collectionPath0 = Flamingo.instance.rootReference
          .collection(_collectionName(T))
          .path;
      return id != null ? '$collectionPath0/$id' : collectionPath0;
    }
  }

  /// Field
  Timestamp? _createdAt;

  /// When this was saved first. It is null if it is not saved.
  Timestamp? get createdAt => _createdAt;

  Timestamp? _updatedAt;

  /// When this was saved last. It is null if it is not saved.
  Timestamp? get updatedAt => _updatedAt;

  /// The document ID.
  String get id => _reference?.id ?? _id ?? reference.id;

  /// The name of the collection in [Flamingo.rootReference], which is used when
  /// the collection is not specified by the constructor.
  ///
  /// The default is the class name in lower case. The class name is changed by
  /// `flutter build web --release` and `--obfuscate`, so override this for those
  /// builds. Otherwise this throws [UnsupportedError] when the collection is
  /// used.
  ///
  /// ```dart
  /// @override
  /// String get modelName => 'user';
  /// ```
  String get modelName => _collectionName(runtimeType);

  /// The collection which is used when it is not specified by the constructor.
  CollectionReference<Map<String, dynamic>> get collectionRootReference =>
      Flamingo.instance.rootReference.collection(modelName);

  /// The path of [collectionRef].
  String get collectionPath => collectionRef.path;

  /// The path of [reference].
  String get documentPath => reference.path;

  /// The collection which has this document.
  CollectionReference<Map<String, dynamic>> get collectionRef =>
      reference.parent;

  /// The reference of this document.
  ///
  /// If it is not specified by the constructor, it is created in
  /// [collectionRootReference] when it is used first.
  DocumentReference<Map<String, dynamic>> get reference =>
      _reference ??= collectionRootReference.doc(_id);
  DocumentReference<Map<String, dynamic>>? _reference;

  /// The ID of [reference] which is not created yet.
  String? _id;

  /// The key of [createdAt] in Firestore.
  String get createdFieldValueKey => documentCreatedAtKey;

  /// The key of [updatedAt] in Firestore.
  String get updatedFieldValueKey => documentUpdatedAtKey;

  /// Data for save
  Map<String, dynamic> toData() => <String, dynamic>{};

  /// Data for load
  void fromData(Map<String, dynamic> data) {}

  /// Completed of create and update and delete.
  void onCompleted(ExecuteType executeType) {}

  /// Set snapshot and documentId.
  void setSnapshot(DocumentSnapshot<Map<String, dynamic>> snap) {
    _id = snap.id;
    if (_reference case final reference? when reference.id != snap.id) {
      _reference = reference.parent.doc(snap.id);
    }
    // data() decodes all the fields every time.
    final data = snap.data();
    if (data != null) {
      _fromAt(data);
      fromData(data);
    }
  }

  /// Takes over [reference], [createdAt] and [updatedAt] of [source].
  ///
  /// This is for the generated `copyWith`.
  void copyMetadata(Document<dynamic> source) {
    _reference = source.reference;
    _createdAt = source._createdAt;
    _updatedAt = source._updatedAt;
  }

  /// Changes [createdAt] and [updatedAt] of this instance.
  void setAt({
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    _createdAt = createdAt;
    _updatedAt = updatedAt;
  }

  /// Private method
  ///
  /// This uses [Flamingo.rootReference] to tell that Firestore is used, for
  /// [Flamingo.configureEmulator].
  static FirebaseFirestore get _firestore =>
      Flamingo.instance.rootReference.firestore;

  void _fromAt(Map<String, dynamic> data) {
    _createdAt = _timestamp(data, createdFieldValueKey) ?? _createdAt;
    _updatedAt = _timestamp(data, updatedFieldValueKey) ?? _updatedAt;
  }

  Timestamp? _timestamp(Map<String, dynamic> data, String key) {
    final dynamic value = data[key];
    return value is Timestamp ? value : timestampFromMap(data, key);
  }

  static String _collectionName(Type type) {
    if (_isObfuscated) {
      throw UnsupportedError(
        'The collection name is unknown because the class name is changed to '
        '$type by the build. Override modelName of the document, or specify '
        'collectionPath.',
      );
    }
    return '$type'.split(' ').first.toLowerCase();
  }

  static final bool _isObfuscated = '$_ClassNameProbe' != '_ClassNameProbe';
}

/// Its name is changed if the build minifies or obfuscates the code.
class _ClassNameProbe {}
