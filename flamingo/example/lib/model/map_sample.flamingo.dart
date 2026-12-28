// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'map_sample.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum MapSampleKey { strMap, intMap, doubleMap, boolMap, listStrMap }

extension MapSampleKeyExtension on MapSampleKey {
  String get value {
    switch (this) {
      case MapSampleKey.strMap:
        return 'strMap';
      case MapSampleKey.intMap:
        return 'intMap';
      case MapSampleKey.doubleMap:
        return 'doubleMap';
      case MapSampleKey.boolMap:
        return 'boolMap';
      case MapSampleKey.listStrMap:
        return 'listStrMap';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(MapSample doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'strMap', doc.strMap);
  Helper.writeNotNull(data, 'intMap', doc.intMap);
  Helper.writeNotNull(data, 'doubleMap', doc.doubleMap);
  Helper.writeNotNull(data, 'boolMap', doc.boolMap);
  Helper.writeNotNull(data, 'listStrMap', doc.listStrMap);

  return data;
}

/// For load data
void _$fromData(MapSample doc, Map<String, dynamic> data) {
  doc.strMap = Helper.valueMapFromKey<String, String>(data, 'strMap');
  doc.intMap = Helper.valueMapFromKey<String, int>(data, 'intMap');
  doc.doubleMap = Helper.valueMapFromKey<String, double>(data, 'doubleMap');
  doc.boolMap = Helper.valueMapFromKey<String, bool>(data, 'boolMap');
  doc.listStrMap = Helper.valueMapListFromKey<String, String>(
    data,
    'listStrMap',
  );
}

extension MapSampleCopyWithExtension on MapSample {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  MapSample Function({
    Map<String, String>? strMap,
    Map<String, int>? intMap,
    Map<String, double>? doubleMap,
    Map<String, bool>? boolMap,
    List<Map<String, String>>? listStrMap,
  })
  get copyWith =>
      ({
        Object? strMap = Helper.unspecified,
        Object? intMap = Helper.unspecified,
        Object? doubleMap = Helper.unspecified,
        Object? boolMap = Helper.unspecified,
        Object? listStrMap = Helper.unspecified,
      }) => MapSample(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..strMap = identical(strMap, Helper.unspecified)
            ? Helper.copyNullable(this.strMap, (v0) => {...v0})
            : strMap as Map<String, String>?
        ..intMap = identical(intMap, Helper.unspecified)
            ? Helper.copyNullable(this.intMap, (v0) => {...v0})
            : intMap as Map<String, int>?
        ..doubleMap = identical(doubleMap, Helper.unspecified)
            ? Helper.copyNullable(this.doubleMap, (v0) => {...v0})
            : doubleMap as Map<String, double>?
        ..boolMap = identical(boolMap, Helper.unspecified)
            ? Helper.copyNullable(this.boolMap, (v0) => {...v0})
            : boolMap as Map<String, bool>?
        ..listStrMap = identical(listStrMap, Helper.unspecified)
            ? Helper.copyNullable(
                this.listStrMap,
                (v0) => [
                  for (final e0 in v0) {...e0},
                ],
              )
            : listStrMap as List<Map<String, String>>?;
}
