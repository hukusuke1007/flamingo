import 'dart:async';

import '../flamingo.dart';
import 'model/increment.dart' show SavingIncrements;

/// The interface of [DocumentAccessor].
abstract class DocumentAccessorRepository {
  /// Creates or merges the document.
  ///
  /// The fields which [Document.toData] does not have remain in Firestore. See
  /// [Batch.save].
  Future<void> save<T extends Document<T>>(Document<T> document);

  /// Adds [value] to the field, and returns [entity], whose value is updated.
  ///
  /// [Increment.incrementValue] of [entity] is not saved by this.
  Future<Increment<T>> increment<T extends num>(
    Increment<T> entity,
    DocumentReference reference, {
    num value,
    required String fieldName,
  });

  /// Updates the fields of [Document.toData].
  ///
  /// This throws an error if the document does not exist.
  Future<void> update<T extends Document<T>>(Document<T> document);

  /// Deletes the document. The sub collections are not deleted.
  Future<void> delete<T extends Document<T>>(Document<T> document);

  /// Loads the data into [document], and returns it.
  ///
  /// Returns null if the document does not exist. [fromCache] is called with the
  /// cache, or null if it is not cached, before loading from [source].
  Future<T?> load<T extends Document<T>>(
    Document<T> document, {
    Source source = Source.serverAndCache,
    void Function(T?)? fromCache,
  });

  /// Loads from the cache, or from the server if it is not cached.
  Future<T?> loadCache<T extends Document<T>>(Document<T> document);

  /// Loads from the cache. Returns null if it is not cached.
  Future<T?> loadCacheOnly<T extends Document<T>>(Document<T> document);

  /// Creates or merges [values].
  ///
  /// The timestamps are added if [isTimestamp] is true.
  Future<void> saveRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String createdFieldValueKey = documentCreatedAtKey,
    String updatedFieldValueKey = documentUpdatedAtKey,
  });

  /// Updates the fields of [values].
  ///
  /// The timestamp is added if [isTimestamp] is true.
  Future<void> updateRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String updatedFieldValueKey = documentUpdatedAtKey,
  });

  /// Deletes the document of [reference].
  Future<void> deleteWithReference(DocumentReference reference);
}

/// Loads and writes a [Document]. Use [Batch] to write two or more documents.
class DocumentAccessor implements DocumentAccessorRepository {
  @override
  Future<void> save<T extends Document<T>>(Document<T> document) async {
    final batch = Batch()..save(document);
    await batch.commit();
  }

  @override
  Future<Increment<T>> increment<T extends num>(
    Increment<T> entity,
    DocumentReference reference, {
    num value = 1,
    required String fieldName,
    bool? isClear,
    String updatedFieldValueKey = documentUpdatedAtKey,
  }) async {
    final isReset = isClear ?? false;
    final isDouble = entity is Increment<double>;
    final batch = Batch();
    // This throws an error before the commit if [T] can't have the value.
    final increments = SavingIncrements.of(
      entity,
      value: value,
      isClear: isReset,
    );
    try {
      batch.updateRaw(
        entity.toData(
          isReset ? (isDouble ? 0.0 : 0) : value,
          fieldName: fieldName,
          isClear: isReset,
        ),
        reference,
        isTimestamp: true,
        updatedFieldValueKey: updatedFieldValueKey,
      );
      await batch.commit();
    } on Object {
      increments.rollback();
      rethrow;
    }
    increments
      ..commit()
      ..close();
    return entity;
  }

  @override
  Future<void> update<T extends Document<T>>(Document<T> document) async {
    final batch = Batch()..update(document);
    await batch.commit();
  }

  @override
  Future<void> delete<T extends Document<T>>(Document<T> document) async {
    final batch = Batch()..delete(document);
    await batch.commit();
  }

  @override
  Future<T?> load<T extends Document<T>>(
    Document<T> document, {
    Source source = Source.serverAndCache,
    void Function(T?)? fromCache,
  }) async {
    if (fromCache != null) {
      fromCache(await loadCacheOnly(document));
    }
    return await _load(document, source);
  }

  @override
  Future<T?> loadCache<T extends Document<T>>(Document<T> document) async {
    return await loadCacheOnly(document) ??
        await _load(document, Source.serverAndCache);
  }

  @override
  Future<T?> loadCacheOnly<T extends Document<T>>(Document<T> document) async {
    try {
      return await _load(document, Source.cache);
    } on Exception catch (_) {
      // The document is not cached.
      return null;
    }
  }

  Future<T?> _load<T extends Document<T>>(
    Document<T> document,
    Source source,
  ) async {
    final documentSnapshot = await document.reference.get(
      GetOptions(source: source),
    );
    if (documentSnapshot.exists) {
      document.setSnapshot(documentSnapshot);
      return document as T;
    }
    return null;
  }

  @override
  Future<void> saveRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String createdFieldValueKey = documentCreatedAtKey,
    String updatedFieldValueKey = documentUpdatedAtKey,
  }) async {
    final batch = Batch()
      ..saveRaw(
        values,
        reference,
        isTimestamp: isTimestamp,
        createdFieldValueKey: createdFieldValueKey,
        updatedFieldValueKey: updatedFieldValueKey,
      );
    await batch.commit();
  }

  @override
  Future<void> updateRaw(
    Map<String, dynamic> values,
    DocumentReference reference, {
    bool isTimestamp = false,
    String updatedFieldValueKey = documentUpdatedAtKey,
  }) async {
    final batch = Batch()
      ..updateRaw(
        values,
        reference,
        isTimestamp: isTimestamp,
        updatedFieldValueKey: updatedFieldValueKey,
      );
    await batch.commit();
  }

  @override
  Future<void> deleteWithReference(DocumentReference reference) async {
    final batch = Batch()..deleteWithReference(reference);
    await batch.commit();
  }
}
