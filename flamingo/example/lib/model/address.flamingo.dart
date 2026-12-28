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

extension AddressCopyWithExtension on Address {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Address Function({String? postCode, String? country}) get copyWith =>
      ({
        Object? postCode = Helper.unspecified,
        Object? country = Helper.unspecified,
      }) => Address()
        ..postCode = identical(postCode, Helper.unspecified)
            ? this.postCode
            : postCode as String?
        ..country = identical(country, Helper.unspecified)
            ? this.country
            : country as String?;
}
