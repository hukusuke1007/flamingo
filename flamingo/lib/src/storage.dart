import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:universal_io/io.dart';

import '../flamingo.dart';

/// The interface of [Storage].
abstract class StorageRepository {
  /// The instance of Cloud Storage.
  FirebaseStorage get storage;

  /// The progress of the uploads. Call [fetch] before using this.
  Stream<TaskSnapshot> get uploader;

  /// Returns the reference of [storageFile].
  Reference ref(StorageFile storageFile);

  /// Uploads [data] to [folderPath].
  ///
  /// The name is random if [filename] is null. Do not change or delete the file
  /// until this is completed, because it is read while uploading.
  Future<StorageFile> save(
    String folderPath,
    File data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  });

  /// Uploads [data], which is Blob of the browser, to [folderPath].
  Future<StorageFile> saveBlob(
    String folderPath,
    dynamic data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  });

  /// Uploads [data], and saves the information in the field [folderName] of the
  /// document.
  Future<StorageFile> saveWithDoc(
    DocumentReference reference,
    String folderName,
    File data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  });

  /// Uploads [data], which is Blob of the browser, and saves the information in
  /// the field [folderName] of the document.
  Future<StorageFile> saveBlobWithDoc(
    DocumentReference reference,
    String folderName,
    dynamic data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  });

  /// Returns the URL to download [storageFile].
  Future<String> getDownloadUrl(StorageFile storageFile);

  /// Returns the URL to download the file of [filePath].
  Future<String> getDownloadUrlWithPath(String filePath);

  /// Downloads [storageFile]. This throws an error if it is larger than
  /// [maxSize], which is 10 MB by default.
  Future<Uint8List?> getData(StorageFile storageFile, [int maxSize]);

  /// Downloads the file of [filePath]. This throws an error if it is larger than
  /// [maxSize], which is 10 MB by default.
  Future<Uint8List?> getDataWithPath(String filePath, [int maxSize]);

  /// Deletes [storageFile], and calls [StorageFile.deleted].
  Future<void> delete(StorageFile storageFile);

  /// Deletes the file of [filePath].
  Future<void> deleteWithPath(String filePath);

  /// Deletes [storageFile] and the field [folderName] of the document.
  ///
  /// The field is set to null if [isNotNull] is false.
  Future<void> deleteWithDoc(
    DocumentReference reference,
    String folderName,
    StorageFile storageFile, {
    bool isNotNull = true,
  });

  /// Starts [uploader].
  void fetch();

  /// Closes [uploader].
  void dispose();
}

/// Uploads, downloads and deletes the files in Cloud Storage.
class Storage implements StorageRepository {
  /// Uses the storage of `Flamingo` if [storage] is null.
  Storage({
    FirebaseStorage? storage,
  }) : storage = storage ?? storageInstance;

  /// Returns a random name.
  static String fileName({int? length}) => Helper.randomString(length: length);

  @override
  final FirebaseStorage storage;

  PublishSubject<TaskSnapshot>? _uploader;

  @override
  Stream<TaskSnapshot> get uploader {
    assert(_uploader != null, 'uploader is null. Please call fetch().');
    return _uploader!.stream;
  }

  @override
  Reference ref(StorageFile storageFile) =>
      storage.ref().child(storageFile.path);

  @override
  Future<StorageFile> save(
    String folderPath,
    File data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  }) async {
    // putFile() does not load the file into the memory of Dart, but it is not
    // supported on web.
    final bytes = kIsWeb ? await data.readAsBytes() : null;
    return await _upload(
      folderPath,
      (ref, settableMetadata) => bytes != null
          ? ref.putData(bytes, settableMetadata)
          : ref.putFile(data, settableMetadata),
      filename: filename,
      mimeType: mimeType,
      metadata: metadata,
      additionalData: additionalData,
    );
  }

  @override
  Future<StorageFile> saveBlob(
    String folderPath,
    dynamic data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  }) => _upload(
    folderPath,
    (ref, settableMetadata) => ref.putBlob(data, settableMetadata),
    filename: filename,
    mimeType: mimeType,
    metadata: metadata,
    additionalData: additionalData,
  );

  @override
  Future<StorageFile> saveWithDoc(
    DocumentReference reference,
    String folderName,
    File data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  }) async {
    final folderPath = '${reference.path}/$folderName';
    final storageFile = await save(
      folderPath,
      data,
      filename: filename,
      mimeType: mimeType,
      metadata: metadata,
      additionalData: additionalData,
    );
    await _saveDoc(reference, folderName, storageFile);
    return storageFile;
  }

  @override
  Future<StorageFile> saveBlobWithDoc(
    DocumentReference reference,
    String folderName,
    dynamic data, {
    String? filename,
    String mimeType = mimeTypeApplicationOctetStream,
    Map<String, String> metadata = const <String, String>{},
    Map<String, dynamic> additionalData = const <String, dynamic>{},
  }) async {
    final folderPath = '${reference.path}/$folderName';
    final storageFile = await saveBlob(
      folderPath,
      data,
      filename: filename,
      mimeType: mimeType,
      metadata: metadata,
      additionalData: additionalData,
    );
    await _saveDoc(reference, folderName, storageFile);
    return storageFile;
  }

  @override
  Future<String> getDownloadUrl(StorageFile storageFile) =>
      getDownloadUrlWithPath(storageFile.path);

  @override
  Future<String> getDownloadUrlWithPath(String filePath) =>
      storage.ref().child(filePath).getDownloadURL();

  @override
  Future<Uint8List?> getData(
    StorageFile storageFile, [
    int maxSize = 10485760,
  ]) => getDataWithPath(storageFile.path, maxSize);

  @override
  Future<Uint8List?> getDataWithPath(
    String filePath, [
    int maxSize = 10485760,
  ]) => storage.ref().child(filePath).getData(maxSize);

  @override
  Future<void> delete(StorageFile storageFile) async {
    final ref = storage.ref().child(storageFile.path);
    await ref.delete();
    storageFile.deleted();
  }

  @override
  Future<void> deleteWithPath(String filePath) async {
    final ref = storage.ref().child(filePath);
    await ref.delete();
  }

  @override
  Future<void> deleteWithDoc(
    DocumentReference reference,
    String folderName,
    StorageFile storageFile, {
    bool isNotNull = true,
  }) async {
    try {
      await delete(storageFile);
    } on FirebaseException catch (e) {
      // The file is already deleted if the previous call failed to update the
      // document.
      if (e.code != 'object-not-found') {
        rethrow;
      }
      storageFile.deleted();
    }
    await DocumentAccessor().updateRaw(
      <String, dynamic>{folderName: isNotNull ? FieldValue.delete() : null},
      reference,
    );
  }

  @override
  void fetch() {
    _uploader ??= PublishSubject<TaskSnapshot>();
  }

  @override
  void dispose() {
    unawaited(_uploader?.close());
    _uploader = null;
  }

  Future<StorageFile> _upload(
    String folderPath,
    UploadTask Function(Reference, SettableMetadata) put, {
    required String? filename,
    required String mimeType,
    required Map<String, String> metadata,
    required Map<String, dynamic> additionalData,
  }) async {
    final name = filename ?? Storage.fileName();
    final path = '$folderPath/$name';
    final ref = storage.ref().child(path);
    final uploadTask = put(
      ref,
      SettableMetadata(contentType: mimeType, customMetadata: metadata),
    );
    _notify(uploadTask);
    await uploadTask;
    return StorageFile(
      name: name,
      url: await ref.getDownloadURL(),
      path: path,
      mimeType: mimeType,
      metadata: metadata,
      additionalData: additionalData,
    );
  }

  void _notify(UploadTask uploadTask) {
    final uploader = _uploader;
    if (uploader == null) {
      return;
    }
    uploadTask.snapshotEvents.listen(
      (snapshot) {
        // It is closed if [dispose] is called while uploading.
        if (!uploader.isClosed) {
          uploader.add(snapshot);
        }
      },
      // The same error is thrown by awaiting the task.
      onError: (Object _) {},
    );
  }

  Future<void> _saveDoc(
    DocumentReference reference,
    String folderName,
    StorageFile storageFile,
  ) => DocumentAccessor().saveRaw(
    <String, dynamic>{folderName: storageFile.toJson()},
    reference,
  );
}
