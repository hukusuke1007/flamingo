// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'count.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum CountKey { userId, count }

extension CountKeyExtension on CountKey {
  String get value {
    switch (this) {
      case CountKey.userId:
        return 'userId';
      case CountKey.count:
        return 'count';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Count doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'userId', doc.userId);
  Helper.writeNotNull(data, 'count', doc.count);

  return data;
}

/// For load data
void _$fromData(Count doc, Map<String, dynamic> data) {
  doc.userId = Helper.valueFromKey<String?>(data, 'userId', defaultValue: null);
  doc.count = Helper.valueFromKey<int?>(data, 'count', defaultValue: null);
}

extension CountCopyWithExtension on Count {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Count Function({String? userId, int? count}) get copyWith =>
      ({
        Object? userId = Helper.unspecified,
        Object? count = Helper.unspecified,
      }) => Count(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..userId = identical(userId, Helper.unspecified)
            ? this.userId
            : userId as String?
        ..count = identical(count, Helper.unspecified)
            ? this.count
            : count as int?;
}
