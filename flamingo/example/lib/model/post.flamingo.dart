// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'post.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum PostKey { file, files }

extension PostKeyExtension on PostKey {
  String get value {
    switch (this) {
      case PostKey.file:
        return 'file';
      case PostKey.files:
        return 'files';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Post doc) {
  final data = <String, dynamic>{};

  Helper.writeStorageNotNull(data, 'file', doc.file, isSetNull: true);
  Helper.writeStorageListNotNull(data, 'files', doc.files, isSetNull: true);

  return data;
}

/// For load data
void _$fromData(Post doc, Map<String, dynamic> data) {
  doc.file = Helper.storageFile(data, 'file');
  doc.files = Helper.storageFiles(data, 'files');
}

extension PostCopyWithExtension on Post {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// Changing the copy does not affect the original, because the lists, the
  /// maps and the models in it are also copied.
  Post Function({StorageFile? file, List<StorageFile>? files}) get copyWith =>
      ({
        Object? file = Helper.unspecified,
        Object? files = Helper.unspecified,
      }) => Post(id: this.id)
        ..copyMetadata(this)
        ..file = identical(file, Helper.unspecified)
            ? switch (this.file) {
                final v0? => v0.copy(),
                null => null,
              }
            : file as StorageFile?
        ..files = identical(files, Helper.unspecified)
            ? switch (this.files) {
                final v0? => [for (final e0 in v0) e0.copy()],
                null => null,
              }
            : files as List<StorageFile>?;
}
