// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'public.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum PublicKey { domain }

extension PublicKeyExtension on PublicKey {
  String get value {
    switch (this) {
      case PublicKey.domain:
        return 'domain';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Public<dynamic> doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'domain', doc.domain);

  return data;
}

/// For load data
void _$fromData(Public<dynamic> doc, Map<String, dynamic> data) {
  doc.domain = Helper.valueFromKey<String?>(data, 'domain', defaultValue: null);
}

// copyWith of Public is not generated because it is abstract or generic.
