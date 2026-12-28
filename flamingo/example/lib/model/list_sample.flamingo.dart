// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'list_sample.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum ListSampleKey { strList, intList, doubleList, boolList, filesA, filesB }

extension ListSampleKeyExtension on ListSampleKey {
  String get value {
    switch (this) {
      case ListSampleKey.strList:
        return 'strList';
      case ListSampleKey.intList:
        return 'intList';
      case ListSampleKey.doubleList:
        return 'doubleList';
      case ListSampleKey.boolList:
        return 'boolList';
      case ListSampleKey.filesA:
        return 'filesA';
      case ListSampleKey.filesB:
        return 'filesB';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(ListSample doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'strList', doc.strList);
  Helper.writeNotNull(data, 'intList', doc.intList);
  Helper.writeNotNull(data, 'doubleList', doc.doubleList);
  Helper.writeNotNull(data, 'boolList', doc.boolList);

  Helper.writeStorageList(data, 'filesA', doc.filesA, isSetNull: true);
  Helper.writeStorageListNotNull(data, 'filesB', doc.filesB, isSetNull: true);

  return data;
}

/// For load data
void _$fromData(ListSample doc, Map<String, dynamic> data) {
  doc.strList = Helper.valueListFromKey<String>(data, 'strList');
  doc.intList = Helper.valueListFromKey<int>(data, 'intList');
  doc.doubleList = Helper.valueListFromKey<double>(data, 'doubleList');
  doc.boolList = Helper.valueListFromKey<bool>(data, 'boolList');
  doc.filesA = Helper.storageFiles(data, 'filesA');
  doc.filesB = Helper.storageFiles(data, 'filesB');
}

extension ListSampleCopyWithExtension on ListSample {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// Changing the copy does not affect the original, because the lists, the
  /// maps and the models in it are also copied.
  ListSample Function({
    List<String>? strList,
    List<int>? intList,
    List<double>? doubleList,
    List<bool>? boolList,
    List<StorageFile>? filesA,
    List<StorageFile>? filesB,
  })
  get copyWith =>
      ({
        Object? strList = Helper.unspecified,
        Object? intList = Helper.unspecified,
        Object? doubleList = Helper.unspecified,
        Object? boolList = Helper.unspecified,
        Object? filesA = Helper.unspecified,
        Object? filesB = Helper.unspecified,
      }) => ListSample(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..strList = identical(strList, Helper.unspecified)
            ? switch (this.strList) {
                final v0? => [...v0],
                null => null,
              }
            : strList as List<String>?
        ..intList = identical(intList, Helper.unspecified)
            ? switch (this.intList) {
                final v0? => [...v0],
                null => null,
              }
            : intList as List<int>?
        ..doubleList = identical(doubleList, Helper.unspecified)
            ? switch (this.doubleList) {
                final v0? => [...v0],
                null => null,
              }
            : doubleList as List<double>?
        ..boolList = identical(boolList, Helper.unspecified)
            ? switch (this.boolList) {
                final v0? => [...v0],
                null => null,
              }
            : boolList as List<bool>?
        ..filesA = identical(filesA, Helper.unspecified)
            ? switch (this.filesA) {
                final v0? => [for (final e0 in v0) e0.copy()],
                null => null,
              }
            : filesA as List<StorageFile>?
        ..filesB = identical(filesB, Helper.unspecified)
            ? switch (this.filesB) {
                final v0? => [for (final e0 in v0) e0.copy()],
                null => null,
              }
            : filesB as List<StorageFile>?;
}
