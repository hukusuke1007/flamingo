import '../constants.dart';
import '../helper/helper.dart';

/// The information of the file in Cloud Storage.
class StorageFile {
  /// [additionalData] and [metadata] are copied, so changing the original maps
  /// does not affect this.
  StorageFile({
    required this.name,
    required this.path,
    required this.url,
    this.mimeType = mimeTypeApplicationOctetStream,
    Map<String, dynamic>? additionalData = const <String, dynamic>{},
    Map<String, String>? metadata = const <String, String>{},
  }) : additionalData = additionalData != null ? {...additionalData} : null,
       metadata = metadata != null ? {...metadata} : null;

  /// Creates the instance from the data in Firestore.
  factory StorageFile.fromJson(Map<String, dynamic> json) => StorageFile(
    name: json['name'] as String,
    path: json['path'] as String,
    url: json['url'] as String,
    mimeType: json['mimeType'] as String? ?? mimeTypeApplicationOctetStream,
    additionalData: (json['additionalData'] as Map?)?.cast<String, dynamic>(),
    metadata: (json['metadata'] as Map?)?.cast<String, String>(),
  );

  /// Whether the file was deleted. The deleted file is not saved in Firestore.
  bool get isDeleted => _isDeleted;
  bool _isDeleted = false;

  /// The file name.
  final String name;

  /// The path in Cloud Storage.
  final String path;

  /// The URL to download the file.
  final String url;

  /// The MIME type of the file.
  final String mimeType;

  /// The data which is saved only in Firestore.
  final Map<String, dynamic>? additionalData;

  /// The custom metadata of the file in Cloud Storage.
  final Map<String, String>? metadata;

  /// Returns the data to be saved in Firestore.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'path': path,
    'url': url,
    'mimeType': mimeType,
    'additionalData': additionalData,
    'metadata': metadata,
  };

  /// Sets [isDeleted]. This does not delete the file. Use `Storage.delete`.
  void deleted() => _isDeleted = true;

  /// Returns the copy which does not share [additionalData] and [metadata].
  StorageFile copy() => StorageFile(
    name: name,
    path: path,
    url: url,
    mimeType: mimeType,
    additionalData: Helper.copyValue(additionalData) as Map<String, dynamic>?,
    metadata: metadata,
  ).._isDeleted = _isDeleted;
}
