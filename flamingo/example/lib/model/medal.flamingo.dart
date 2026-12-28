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
