// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'app_user.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum AppUserKey {
  name,
  username,
  firstName,
  lastName,
  email,
  phoneNumber,
  photoUrl,
  newMessagesCount,
}

extension AppUserKeyExtension on AppUserKey {
  String get value {
    switch (this) {
      case AppUserKey.name:
        return 'name';
      case AppUserKey.username:
        return 'username';
      case AppUserKey.firstName:
        return 'firstName';
      case AppUserKey.lastName:
        return 'lastName';
      case AppUserKey.email:
        return 'email';
      case AppUserKey.phoneNumber:
        return 'phoneNumber';
      case AppUserKey.photoUrl:
        return 'photoUrl';
      case AppUserKey.newMessagesCount:
        return 'newMessagesCount';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(AppUser doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);
  Helper.writeNotNull(data, 'username', doc.username);
  Helper.writeNotNull(data, 'firstName', doc.firstName);
  Helper.writeNotNull(data, 'lastName', doc.lastName);
  Helper.writeNotNull(data, 'email', doc.email);
  Helper.writeNotNull(data, 'phoneNumber', doc.phoneNumber);
  Helper.writeNotNull(data, 'photoUrl', doc.photoUrl);
  Helper.writeIncrement(data, doc.newMessagesCount, 'newMessagesCount');

  return data;
}

/// For load data
void _$fromData(AppUser doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
  doc.username = Helper.valueFromKey<String?>(
    data,
    'username',
    defaultValue: null,
  );
  doc.firstName = Helper.valueFromKey<String?>(
    data,
    'firstName',
    defaultValue: null,
  );
  doc.lastName = Helper.valueFromKey<String?>(
    data,
    'lastName',
    defaultValue: null,
  );
  doc.email = Helper.valueFromKey<String?>(data, 'email', defaultValue: null);
  doc.phoneNumber = Helper.valueFromKey<String?>(
    data,
    'phoneNumber',
    defaultValue: null,
  );
  doc.photoUrl = Helper.valueFromKey<String?>(
    data,
    'photoUrl',
    defaultValue: null,
  );
  doc.newMessagesCount = Helper.valueFromIncrement<int>(
    data,
    'newMessagesCount',
  );
}

extension AppUserCopyWithExtension on AppUser {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  AppUser Function({
    String? name,
    String? username,
    String? firstName,
    String? lastName,
    String? email,
    String? phoneNumber,
    String? photoUrl,
    Increment<int> newMessagesCount,
  })
  get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? username = Helper.unspecified,
        Object? firstName = Helper.unspecified,
        Object? lastName = Helper.unspecified,
        Object? email = Helper.unspecified,
        Object? phoneNumber = Helper.unspecified,
        Object? photoUrl = Helper.unspecified,
        Object? newMessagesCount = Helper.unspecified,
      }) => AppUser(id: this.id)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?
        ..username = identical(username, Helper.unspecified)
            ? this.username
            : username as String?
        ..firstName = identical(firstName, Helper.unspecified)
            ? this.firstName
            : firstName as String?
        ..lastName = identical(lastName, Helper.unspecified)
            ? this.lastName
            : lastName as String?
        ..email = identical(email, Helper.unspecified)
            ? this.email
            : email as String?
        ..phoneNumber = identical(phoneNumber, Helper.unspecified)
            ? this.phoneNumber
            : phoneNumber as String?
        ..photoUrl = identical(photoUrl, Helper.unspecified)
            ? this.photoUrl
            : photoUrl as String?
        ..newMessagesCount = identical(newMessagesCount, Helper.unspecified)
            ? this.newMessagesCount.copy()
            : newMessagesCount as Increment<int>;
}
