// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'user.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum UserKey { name, setting }

extension UserKeyExtension on UserKey {
  String get value {
    switch (this) {
      case UserKey.name:
        return 'name';
      case UserKey.setting:
        return 'setting';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(User doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);

  return data;
}

/// For load data
void _$fromData(User doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
}

extension UserCopyWithExtension on User {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  User Function({String? name, String? domain}) get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? domain = Helper.unspecified,
      }) => User(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?
        ..domain = identical(domain, Helper.unspecified)
            ? this.domain
            : domain as String?;
}
