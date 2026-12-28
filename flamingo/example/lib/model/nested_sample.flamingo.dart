// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'nested_sample.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum NestedSampleKey {
  doubles,
  listMap,
  mapMap,
  listMapList,
  tags,
  date,
  dates,
  name,
}

extension NestedSampleKeyExtension on NestedSampleKey {
  String get value {
    switch (this) {
      case NestedSampleKey.doubles:
        return 'doubles';
      case NestedSampleKey.listMap:
        return 'listMap';
      case NestedSampleKey.mapMap:
        return 'mapMap';
      case NestedSampleKey.listMapList:
        return 'listMapList';
      case NestedSampleKey.tags:
        return 'tags';
      case NestedSampleKey.date:
        return 'date';
      case NestedSampleKey.dates:
        return 'dates';
      case NestedSampleKey.name:
        return 'name';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(NestedSample doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'doubles', doc.doubles);
  Helper.writeNotNull(data, 'listMap', doc.listMap);
  Helper.writeNotNull(data, 'mapMap', doc.mapMap);
  Helper.writeNotNull(data, 'listMapList', doc.listMapList);
  Helper.writeNotNull(data, 'tags', doc.tags);
  Helper.writeNotNull(data, 'date', doc.date);
  Helper.writeNotNull(data, 'dates', doc.dates);
  Helper.writeNotNull(data, 'name', doc.name);

  return data;
}

/// For load data
void _$fromData(NestedSample doc, Map<String, dynamic> data) {
  doc.doubles = Helper.valueMapFromKey<String, double>(data, 'doubles') ?? {};
  doc.listMap = data['listMap'] != null
      ? {
          for (final e0 in (data['listMap'] as Map<dynamic, dynamic>).entries)
            e0.key as String: [
              for (final dynamic e1 in e0.value as List<dynamic>)
                (e1 as num).toInt(),
            ],
        }
      : null;
  doc.mapMap = data['mapMap'] != null
      ? {
          for (final e0 in (data['mapMap'] as Map<dynamic, dynamic>).entries)
            e0.key as String: {
              for (final e1 in (e0.value as Map<dynamic, dynamic>).entries)
                e1.key as String: (e1.value as num?)?.toDouble(),
            },
        }
      : {};
  doc.listMapList = data['listMapList'] != null
      ? [
          for (final dynamic e0 in data['listMapList'] as List<dynamic>)
            {
              for (final e1 in (e0 as Map<dynamic, dynamic>).entries)
                e1.key as String: [
                  for (final dynamic e2 in e1.value as List<dynamic>)
                    e2 as String,
                ],
            },
        ]
      : null;
  doc.tags = Helper.valueListFromKey<String>(data, 'tags')?.toSet() ?? {};
  doc.date = Helper.valueFromKey<DateTime?>(data, 'date', defaultValue: null);
  doc.dates = data['dates'] != null
      ? {
          for (final e0 in (data['dates'] as Map<dynamic, dynamic>).entries)
            e0.key as String: [
              for (final dynamic e1 in e0.value as List<dynamic>)
                (e1 as Timestamp).toDate(),
            ],
        }
      : null;
  if (data['name'] != null) {
    doc.name = (Helper.valueFromKey<String?>(
      data,
      'name',
      defaultValue: null,
    ))!;
  }
}

extension NestedSampleCopyWithExtension on NestedSample {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  NestedSample Function({
    Map<String, double> doubles,
    Map<String, List<int>>? listMap,
    Map<String, Map<String, double?>> mapMap,
    List<Map<String, List<String>>>? listMapList,
    Set<String> tags,
    DateTime? date,
    Map<String, List<DateTime>>? dates,
    String name,
  })
  get copyWith =>
      ({
        Object? doubles = Helper.unspecified,
        Object? listMap = Helper.unspecified,
        Object? mapMap = Helper.unspecified,
        Object? listMapList = Helper.unspecified,
        Object? tags = Helper.unspecified,
        Object? date = Helper.unspecified,
        Object? dates = Helper.unspecified,
        Object? name = Helper.unspecified,
      }) => NestedSample(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..doubles = identical(doubles, Helper.unspecified)
            ? {...this.doubles}
            : doubles as Map<String, double>
        ..listMap = identical(listMap, Helper.unspecified)
            ? Helper.copyNullable(
                this.listMap,
                (v0) => {
                  for (final e0 in v0.entries) e0.key: [...e0.value],
                },
              )
            : listMap as Map<String, List<int>>?
        ..mapMap = identical(mapMap, Helper.unspecified)
            ? {
                for (final e0 in this.mapMap.entries) e0.key: {...e0.value},
              }
            : mapMap as Map<String, Map<String, double?>>
        ..listMapList = identical(listMapList, Helper.unspecified)
            ? Helper.copyNullable(
                this.listMapList,
                (v0) => [
                  for (final e0 in v0)
                    {
                      for (final e1 in e0.entries) e1.key: [...e1.value],
                    },
                ],
              )
            : listMapList as List<Map<String, List<String>>>?
        ..tags = identical(tags, Helper.unspecified)
            ? {...this.tags}
            : tags as Set<String>
        ..date = identical(date, Helper.unspecified)
            ? this.date
            : date as DateTime?
        ..dates = identical(dates, Helper.unspecified)
            ? Helper.copyNullable(
                this.dates,
                (v0) => {
                  for (final e0 in v0.entries) e0.key: [...e0.value],
                },
              )
            : dates as Map<String, List<DateTime>>?
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String;
}
