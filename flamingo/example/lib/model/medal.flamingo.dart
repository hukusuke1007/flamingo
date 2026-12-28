// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'medal.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum MedalKey { name }

extension MedalKeyExtension on MedalKey {
  String get value {
    switch (this) {
      case MedalKey.name:
        return 'name';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Medal doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);

  return data;
}

/// For load data
void _$fromData(Medal doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
}

extension MedalCopyWithExtension on Medal {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Medal Function({String? name}) get copyWith =>
      ({Object? name = Helper.unspecified}) => Medal()
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?;
}
