// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'address.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum AddressKey { postCode, country }

extension AddressKeyExtension on AddressKey {
  String get value {
    switch (this) {
      case AddressKey.postCode:
        return 'postCode';
      case AddressKey.country:
        return 'country';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Address doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'postCode', doc.postCode);
  Helper.writeNotNull(data, 'country', doc.country);

  return data;
}

/// For load data
void _$fromData(Address doc, Map<String, dynamic> data) {
  doc.postCode = Helper.valueFromKey<String?>(
    data,
    'postCode',
    defaultValue: null,
  );
  doc.country = Helper.valueFromKey<String?>(
    data,
    'country',
    defaultValue: null,
  );
}
