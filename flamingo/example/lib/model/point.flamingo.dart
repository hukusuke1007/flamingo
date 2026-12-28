// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'point.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum PointKey { pointInt, pointDouble }

extension PointKeyExtension on PointKey {
  String get value {
    switch (this) {
      case PointKey.pointInt:
        return 'pointInt';
      case PointKey.pointDouble:
        return 'pointDouble';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Point doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'pointInt', doc.pointInt);
  Helper.writeNotNull(data, 'pointDouble', doc.pointDouble);

  return data;
}

/// For load data
void _$fromData(Point doc, Map<String, dynamic> data) {
  doc.pointInt = Helper.valueFromKey<int?>(
    data,
    'pointInt',
    defaultValue: null,
  );
  doc.pointDouble = Helper.valueFromKey<double?>(
    data,
    'pointDouble',
    defaultValue: null,
  );
}

extension PointCopyWithExtension on Point {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Point Function({int? pointInt, double? pointDouble}) get copyWith =>
      ({
        Object? pointInt = Helper.unspecified,
        Object? pointDouble = Helper.unspecified,
      }) => Point(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..pointInt = identical(pointInt, Helper.unspecified)
            ? this.pointInt
            : pointInt as int?
        ..pointDouble = identical(pointDouble, Helper.unspecified)
            ? this.pointDouble
            : pointDouble as double?;
}
