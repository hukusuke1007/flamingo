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
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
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
            ? Helper.copyNullable(this.strList, (v0) => [...v0])
            : strList as List<String>?
        ..intList = identical(intList, Helper.unspecified)
            ? Helper.copyNullable(this.intList, (v0) => [...v0])
            : intList as List<int>?
        ..doubleList = identical(doubleList, Helper.unspecified)
            ? Helper.copyNullable(this.doubleList, (v0) => [...v0])
            : doubleList as List<double>?
        ..boolList = identical(boolList, Helper.unspecified)
            ? Helper.copyNullable(this.boolList, (v0) => [...v0])
            : boolList as List<bool>?
        ..filesA = identical(filesA, Helper.unspecified)
            ? Helper.copyNullable(
                this.filesA,
                (v0) => [for (final e0 in v0) e0.copy()],
              )
            : filesA as List<StorageFile>?
        ..filesB = identical(filesB, Helper.unspecified)
            ? Helper.copyNullable(
                this.filesB,
                (v0) => [for (final e0 in v0) e0.copy()],
              )
            : filesB as List<StorageFile>?;
}
