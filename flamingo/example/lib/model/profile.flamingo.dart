// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'profile.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum ProfileKey {
  name,
  isEnabled,
  level,
  rate,
  startAt,
  tags,
  scores,
  address,
  histories,
  office,
  files,
}

extension ProfileKeyExtension on ProfileKey {
  String get value {
    switch (this) {
      case ProfileKey.name:
        return 'name';
      case ProfileKey.isEnabled:
        return 'isEnabled';
      case ProfileKey.level:
        return 'level';
      case ProfileKey.rate:
        return 'rate';
      case ProfileKey.startAt:
        return 'startAt';
      case ProfileKey.tags:
        return 'tags';
      case ProfileKey.scores:
        return 'scores';
      case ProfileKey.address:
        return 'address';
      case ProfileKey.histories:
        return 'histories';
      case ProfileKey.office:
        return 'office';
      case ProfileKey.files:
        return 'files';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Profile doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);
  Helper.writeNotNull(data, 'isEnabled', doc.isEnabled);
  Helper.writeNotNull(data, 'level', doc.level);
  Helper.writeNotNull(data, 'rate', doc.rate);
  Helper.writeNotNull(data, 'startAt', doc.startAt);
  Helper.writeNotNull(data, 'tags', doc.tags);
  Helper.writeNotNull(data, 'scores', doc.scores);
  Helper.writeModelNotNull(data, 'address', doc.address);
  Helper.writeModelListNotNull(data, 'histories', doc.histories);
  Helper.writeModel(data, 'office', doc.office);
  Helper.writeStorageListNotNull(data, 'files', doc.files, isSetNull: true);

  return data;
}

/// For load data
void _$fromData(Profile doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String>(data, 'name', defaultValue: 'no name');
  doc.isEnabled = Helper.valueFromKey<bool>(
    data,
    'isEnabled',
    defaultValue: false,
  );
  doc.level = Helper.valueFromKey<int>(data, 'level', defaultValue: 1);
  doc.rate = Helper.valueFromKey<double>(data, 'rate', defaultValue: 0.5);
  if (data['startAt'] is Map) {
    doc.startAt = Helper.timestampFromMap(data, 'startAt') ?? Timestamp(0, 0);
  } else {
    doc.startAt = Helper.valueFromKey<Timestamp>(
      data,
      'startAt',
      defaultValue: Timestamp(0, 0),
    );
  }

  doc.tags = Helper.valueListFromKey<String>(data, 'tags') ?? [];
  doc.scores =
      Helper.valueMapFromKey<String, int>(data, 'scores') ?? {'first': 0};
  final addressValue = Helper.valueMapFromKey<String, dynamic>(data, 'address');
  if (addressValue != null) {
    doc.address = Address(values: addressValue);
  } else {
    doc.address = Address(country: 'japan');
  }

  final historiesValue = Helper.valueMapListFromKey<String, dynamic>(
    data,
    'histories',
  );
  if (historiesValue != null) {
    doc.histories = historiesValue.map((d) => Address(values: d)).toList();
  } else {
    doc.histories = [];
  }

  final officeValue = Helper.valueMapFromKey<String, dynamic>(data, 'office');
  if (officeValue != null) {
    doc.office = Address(values: officeValue);
  } else {
    doc.office = null;
  }

  doc.files = Helper.storageFiles(data, 'files') ?? [];
}

extension ProfileCopyWithExtension on Profile {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Profile Function({
    String name,
    bool isEnabled,
    int level,
    double rate,
    Timestamp startAt,
    List<String> tags,
    Map<String, int> scores,
    Address address,
    List<Address> histories,
    List<StorageFile> files,
    Address? office,
  })
  get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? isEnabled = Helper.unspecified,
        Object? level = Helper.unspecified,
        Object? rate = Helper.unspecified,
        Object? startAt = Helper.unspecified,
        Object? tags = Helper.unspecified,
        Object? scores = Helper.unspecified,
        Object? address = Helper.unspecified,
        Object? histories = Helper.unspecified,
        Object? files = Helper.unspecified,
        Object? office = Helper.unspecified,
      }) => Profile(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String
        ..isEnabled = identical(isEnabled, Helper.unspecified)
            ? this.isEnabled
            : isEnabled as bool
        ..level = identical(level, Helper.unspecified)
            ? this.level
            : level as int
        ..rate = identical(rate, Helper.unspecified)
            ? this.rate
            : rate as double
        ..startAt = identical(startAt, Helper.unspecified)
            ? this.startAt
            : startAt as Timestamp
        ..tags = identical(tags, Helper.unspecified)
            ? [...this.tags]
            : tags as List<String>
        ..scores = identical(scores, Helper.unspecified)
            ? {...this.scores}
            : scores as Map<String, int>
        ..address = identical(address, Helper.unspecified)
            ? AddressCopyWithExtension(this.address).copyWith()
            : address as Address
        ..histories = identical(histories, Helper.unspecified)
            ? [
                for (final e0 in this.histories)
                  AddressCopyWithExtension(e0).copyWith(),
              ]
            : histories as List<Address>
        ..files = identical(files, Helper.unspecified)
            ? [for (final e0 in this.files) e0.copy()]
            : files as List<StorageFile>
        ..office = identical(office, Helper.unspecified)
            ? Helper.copyNullable(
                this.office,
                (v0) => AddressCopyWithExtension(v0).copyWith(),
              )
            : office as Address?;
}
