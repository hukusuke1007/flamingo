import '../flamingo.dart';
import 'model/increment.dart' show SavingIncrements;

/// The interface of [Batch].
abstract class BatchRepository {
  /// Whether a [Document] is added.
  bool get isAddedDocument;

  /// The number of [Document]s. Raw values and references are not included.
  int get addedDocumentCount;

  /// Creates or merges the document.
  ///
  /// `createdAt` is set only when [document] does not have it yet, so it is kept
  /// when a loaded document is saved again.
  void save<T extends Document<T>>(
    Document<T> document, {
    DocumentReference? reference,
  });

  /// Updates the fields of [Document.toData].
  ///
  /// [commit] throws an error if the document does not exist.
  void update<T extends Document<T>>(
    Document<T> document, {
    DocumentReference? reference,
  });

  /// Deletes the document. The sub collections are not deleted.
  void delete<T extends Document<T>>(
    Document<T> document, {
    DocumentReference? reference,
  });

  /// Creates or merges [values].
  ///
  /// The timestamps are added if [isTimestamp] is true.
  void saveRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String createdFieldValueKey = documentCreatedAtKey,
    String updatedFieldValueKey = documentUpdatedAtKey,
  });

  /// Updates the fields of [values].
  ///
  /// The timestamp is added if [isTimestamp] is true.
  void updateRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String updatedFieldValueKey = documentUpdatedAtKey,
  });

  /// Deletes the document of [reference].
  void deleteWithReference(DocumentReference reference);

  /// Commits the batch, and calls `onCompleted` of the documents.
  ///
  /// If it fails, `createdAt`, `updatedAt` and the increments of the documents
  /// are restored.
  /// If `onCompleted` throws an error, it is rethrown after all of them are
  /// called. The documents are already saved in this case.
  Future<void> commit();

  /// Restores `createdAt`, `updatedAt` and the increments of the documents.
  ///
  /// Call this if you do not call [commit] after adding documents. The batch
  /// can't be used after this. If a method to add a write throws an error, this
  /// is called automatically.
  void discard();
}

/// Writes documents at once. All of them fail if one of them fails.
///
/// An instance can be committed only once.
class Batch implements BatchRepository {
  @override
  bool get isAddedDocument => _batchDocument.isNotEmpty;

  @override
  int get addedDocumentCount => _batchDocument.length;

  WriteBatch? _writeBatch;
  FirebaseFirestore? _firestore;
  bool _isDiscarded = false;
  final List<_BatchDocument> _batchDocument = [];

  @override
  void save<T extends Document<T>>(
    Document<T> document, {
    DocumentReference? reference,
  }) {
    final nowAt = Timestamp.now();
    final createdAt = document.createdAt ?? nowAt;
    final documentReference = reference ?? document.reference;
    final increments = _write(
      documentReference,
      (writeBatch) => SavingIncrements.record(
        documentReference,
        document.toData,
        (data) => writeBatch.set(
          documentReference,
          <String, dynamic>{
            ...data,
            document.createdFieldValueKey: createdAt,
            document.updatedFieldValueKey: nowAt,
          },
          SetOptions(merge: true),
        ),
      ),
    );
    _add(
      document,
      ExecuteType.create,
      createdAt: createdAt,
      updatedAt: nowAt,
      increments: increments,
    );
  }

  @override
  void update<T extends Document<T>>(
    Document<T> document, {
    DocumentReference? reference,
  }) {
    final nowAt = Timestamp.now();
    final documentReference = reference ?? document.reference;
    final increments = _write(
      documentReference,
      (writeBatch) => SavingIncrements.record(
        documentReference,
        document.toData,
        (data) => writeBatch.update(documentReference, <String, dynamic>{
          ...data,
          document.updatedFieldValueKey: nowAt,
        }),
      ),
    );
    _add(
      document,
      ExecuteType.update,
      createdAt: document.createdAt,
      updatedAt: nowAt,
      increments: increments,
    );
  }

  @override
  void delete<T extends Document<T>>(
    Document<T> document, {
    DocumentReference? reference,
  }) {
    final documentReference = reference ?? document.reference;
    _write(documentReference, (batch) => batch.delete(documentReference));
    _add(
      document,
      ExecuteType.delete,
      createdAt: document.createdAt,
      updatedAt: document.updatedAt,
    );
  }

  @override
  void saveRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String createdFieldValueKey = documentCreatedAtKey,
    String updatedFieldValueKey = documentUpdatedAtKey,
  }) {
    final nowAt = Timestamp.now();
    _write(
      reference,
      (batch) => batch.set(
        reference,
        <String, dynamic>{
          ...values,
          if (isTimestamp) ...{
            createdFieldValueKey: nowAt,
            updatedFieldValueKey: nowAt,
          },
        },
        SetOptions(merge: true),
      ),
    );
  }

  @override
  void updateRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String updatedFieldValueKey = documentUpdatedAtKey,
  }) {
    _write(
      reference,
      (batch) => batch.update(reference, <String, dynamic>{
        ...values,
        if (isTimestamp) updatedFieldValueKey: Timestamp.now(),
      }),
    );
  }

  @override
  void deleteWithReference(DocumentReference reference) {
    _write(reference, (batch) => batch.delete(reference));
  }

  @override
  Future<void> commit() async {
    if (_isDiscarded) {
      throw StateError(_discardedMessage);
    }
    // The batch can't be used again, so release the documents in any case.
    final documents = [..._batchDocument];
    _batchDocument.clear();
    try {
      await _writeBatch?.commit();
    } on Object {
      _restore(documents);
      rethrow;
    }
    for (final item in documents) {
      item.increments?.commit();
    }
    (Object, StackTrace)? error;
    for (final item in documents) {
      try {
        item.document.onCompleted(item.executeType);
      } on Object catch (e, stackTrace) {
        error ??= (e, stackTrace);
      }
    }
    for (final item in documents) {
      item.increments?.close();
    }
    if (error case (final e, final stackTrace)) {
      Error.throwWithStackTrace(e, stackTrace);
    }
  }

  @override
  void discard() {
    _isDiscarded = true;
    _restore(_batchDocument);
    _batchDocument.clear();
  }

  static const _discardedMessage =
      'The batch can not be used, because discard() was called or adding a '
      'write to it failed.';

  void _restore(List<_BatchDocument> documents) {
    for (final item in documents.reversed) {
      item.restore();
    }
  }

  /// Calls [write]. The batch is not committed without the write if it fails.
  R _write<R>(
    DocumentReference reference,
    R Function(WriteBatch batch) write,
  ) {
    if (_isDiscarded) {
      throw StateError(_discardedMessage);
    }
    try {
      return write(_batchFor(reference));
    } on Object {
      discard();
      rethrow;
    }
  }

  /// Uses Firestore of [reference], which may be different from the default one
  /// such as a named database.
  WriteBatch _batchFor(DocumentReference reference) {
    final firestore = reference.firestore;
    final current = _firestore ??= firestore;
    // `==` of FirebaseFirestore ignores the database.
    if (!identical(firestore, current) &&
        (firestore.app.name != current.app.name ||
            firestore.databaseId != current.databaseId)) {
      throw ArgumentError.value(
        reference,
        'reference',
        'The batch can not write to different databases',
      );
    }
    return _writeBatch ??= firestore.batch();
  }

  void _add(
    Document<dynamic> document,
    ExecuteType executeType, {
    required Timestamp? createdAt,
    required Timestamp? updatedAt,
    SavingIncrements? increments,
  }) {
    _batchDocument.add(
      _BatchDocument(
        document,
        executeType,
        previousCreatedAt: document.createdAt,
        previousUpdatedAt: document.updatedAt,
        updatedAt: updatedAt,
        increments: increments,
      ),
    );
    document.setAt(createdAt: createdAt, updatedAt: updatedAt);
  }
}

class _BatchDocument {
  _BatchDocument(
    this.document,
    this.executeType, {
    required this.previousCreatedAt,
    required this.previousUpdatedAt,
    required this.updatedAt,
    required this.increments,
  });

  final Document<dynamic> document;
  final ExecuteType executeType;
  final Timestamp? previousCreatedAt;
  final Timestamp? previousUpdatedAt;
  final Timestamp? updatedAt;
  final SavingIncrements? increments;

  /// Restores the increments, and the timestamps unless they were changed after
  /// this was added.
  void restore() {
    increments?.rollback();
    if (identical(document.updatedAt, updatedAt)) {
      document.setAt(
        createdAt: previousCreatedAt,
        updatedAt: previousUpdatedAt,
      );
    }
  }
}
