// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'model_sample.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum ModelSampleKey { name, strList, strMap, listStrMap, file }

extension ModelSampleKeyExtension on ModelSampleKey {
  String get value {
    switch (this) {
      case ModelSampleKey.name:
        return 'name';
      case ModelSampleKey.strList:
        return 'strList';
      case ModelSampleKey.strMap:
        return 'strMap';
      case ModelSampleKey.listStrMap:
        return 'listStrMap';
      case ModelSampleKey.file:
        return 'file';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(ModelSample doc) {
  final data = <String, dynamic>{};
  Helper.write(data, 'name', doc.name);
  Helper.write(data, 'strList', doc.strList);
  Helper.write(data, 'strMap', doc.strMap);
  Helper.write(data, 'listStrMap', doc.listStrMap);

  Helper.writeStorage(data, 'file', doc.file, isSetNull: true);

  return data;
}

/// For load data
void _$fromData(ModelSample doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
  doc.strList = Helper.valueListFromKey<String>(data, 'strList');
  doc.strMap = Helper.valueMapFromKey<String, String>(data, 'strMap');
  doc.listStrMap = Helper.valueMapListFromKey<String, String>(
    data,
    'listStrMap',
  );
  doc.file = Helper.storageFile(data, 'file');
}

extension ModelSampleCopyWithExtension on ModelSample {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// Changing the copy does not affect the original, because the lists, the
  /// maps and the models in it are also copied.
  ModelSample Function({
    String? name,
    List<String>? strList,
    Map<String, String>? strMap,
    List<Map<String, String>>? listStrMap,
    StorageFile? file,
  })
  get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? strList = Helper.unspecified,
        Object? strMap = Helper.unspecified,
        Object? listStrMap = Helper.unspecified,
        Object? file = Helper.unspecified,
      }) => ModelSample(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?
        ..strList = identical(strList, Helper.unspecified)
            ? switch (this.strList) {
                final v0? => [...v0],
                null => null,
              }
            : strList as List<String>?
        ..strMap = identical(strMap, Helper.unspecified)
            ? switch (this.strMap) {
                final v0? => {...v0},
                null => null,
              }
            : strMap as Map<String, String>?
        ..listStrMap = identical(listStrMap, Helper.unspecified)
            ? switch (this.listStrMap) {
                final v0? => [
                  for (final e0 in v0) {...e0},
                ],
                null => null,
              }
            : listStrMap as List<Map<String, String>>?
        ..file = identical(file, Helper.unspecified)
            ? switch (this.file) {
                final v0? => v0.copy(),
                null => null,
              }
            : file as StorageFile?;
}
