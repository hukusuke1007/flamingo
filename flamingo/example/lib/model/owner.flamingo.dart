// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'owner.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum OwnerKey { name, address, medals }

extension OwnerKeyExtension on OwnerKey {
  String get value {
    switch (this) {
      case OwnerKey.name:
        return 'name';
      case OwnerKey.address:
        return 'address';
      case OwnerKey.medals:
        return 'medals';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Owner doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);
  Helper.writeModelNotNull(data, 'address', doc.address);
  Helper.writeModelListNotNull(data, 'medals', doc.medals);

  return data;
}

/// For load data
void _$fromData(Owner doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
  final addressValue = Helper.valueMapFromKey<String, dynamic>(data, 'address');
  if (addressValue != null) {
    doc.address = Address(values: addressValue);
  } else {
    doc.address = null;
  }

  final medalsValue = Helper.valueMapListFromKey<String, dynamic>(
    data,
    'medals',
  );
  if (medalsValue != null) {
    doc.medals = medalsValue.map((d) => Medal(values: d)).toList();
  } else {
    doc.medals = null;
  }
}

extension OwnerCopyWithExtension on Owner {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Owner Function({String? name, Address? address, List<Medal>? medals})
  get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? address = Helper.unspecified,
        Object? medals = Helper.unspecified,
      }) => Owner(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?
        ..address = identical(address, Helper.unspecified)
            ? Helper.copyNullable(
                this.address,
                (v0) => AddressCopyWithExtension(v0).copyWith(),
              )
            : address as Address?
        ..medals = identical(medals, Helper.unspecified)
            ? Helper.copyNullable(
                this.medals,
                (v0) => [
                  for (final e0 in v0) MedalCopyWithExtension(e0).copyWith(),
                ],
              )
            : medals as List<Medal>?;
}
