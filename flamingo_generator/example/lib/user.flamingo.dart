// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'user.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum UserKey {
  name,
  profile,
  strList,
  intMap,
  listIntMap,
  point,
  score,
  cartA,
  cartB,
  carts,
  fileA,
  fileB,
  filesA,
  filesB,
  item,
}

extension UserKeyExtension on UserKey {
  String get value {
    switch (this) {
      case UserKey.name:
        return 'name';
      case UserKey.profile:
        return 'profile';
      case UserKey.strList:
        return 'strList';
      case UserKey.intMap:
        return 'intMap';
      case UserKey.listIntMap:
        return 'listIntMap';
      case UserKey.point:
        return 'point';
      case UserKey.score:
        return 'score';
      case UserKey.cartA:
        return 'cartA';
      case UserKey.cartB:
        return 'cartB';
      case UserKey.carts:
        return 'carts';
      case UserKey.fileA:
        return 'fileA';
      case UserKey.fileB:
        return 'image';
      case UserKey.filesA:
        return 'filesA';
      case UserKey.filesB:
        return 'filesB';
      case UserKey.item:
        return 'item';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(User doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);
  Helper.write(data, 'profile', doc.profile);
  Helper.writeNotNull(data, 'strList', doc.strList);
  Helper.writeNotNull(data, 'intMap', doc.intMap);
  Helper.writeNotNull(data, 'listIntMap', doc.listIntMap);
  Helper.writeIncrement(data, doc.point, 'point');
  Helper.writeIncrement(data, doc.score, 'score');
  Helper.writeModelNotNull(data, 'cartA', doc.cartA);
  Helper.writeModel(data, 'cartB', doc.cartB);
  Helper.writeModelListNotNull(data, 'carts', doc.carts);
  Helper.writeStorageNotNull(data, 'fileA', doc.fileA, isSetNull: true);
  Helper.writeStorage(data, 'image', doc.fileB, isSetNull: true);
  Helper.writeStorageListNotNull(data, 'filesA', doc.filesA, isSetNull: true);
  Helper.writeStorageList(data, 'filesB', doc.filesB, isSetNull: true);

  return data;
}

/// For load data
void _$fromData(User doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
  doc.profile = Helper.valueFromKey<String?>(
    data,
    'profile',
    defaultValue: null,
  );
  doc.strList = Helper.valueListFromKey<String>(data, 'strList');
  doc.intMap = Helper.valueMapFromKey<String, int>(data, 'intMap');
  doc.listIntMap = Helper.valueMapListFromKey<String, int>(data, 'listIntMap');
  doc.point = Helper.valueFromIncrement<int>(data, 'point');
  doc.score = Helper.valueFromIncrement<double>(data, 'score');
  final cartAValue = Helper.valueMapFromKey<String, dynamic>(data, 'cartA');
  if (cartAValue != null) {
    doc.cartA = Cart(values: cartAValue);
  } else {
    doc.cartA = null;
  }

  final cartBValue = Helper.valueMapFromKey<String, dynamic>(data, 'cartB');
  if (cartBValue != null) {
    doc.cartB = Cart(values: cartBValue);
  } else {
    doc.cartB = null;
  }

  final cartsValue = Helper.valueMapListFromKey<String, dynamic>(data, 'carts');
  if (cartsValue != null) {
    doc.carts = cartsValue.map((d) => Cart(values: d)).toList();
  } else {
    doc.carts = null;
  }

  doc.fileA = Helper.storageFile(data, 'fileA');
  doc.fileB = Helper.storageFile(data, 'image');
  doc.filesA = Helper.storageFiles(data, 'filesA');
  doc.filesB = Helper.storageFiles(data, 'filesB');
}

extension UserCopyWithExtension on User {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// Changing the copy does not affect the original, because the lists, the
  /// maps and the models in it are also copied.
  User Function({
    String? name,
    String? profile,
    List<String>? strList,
    Map<String, int>? intMap,
    List<Map<String, int>>? listIntMap,
    Increment<int>? point,
    Increment<double>? score,
    Cart? cartA,
    Cart? cartB,
    List<Cart>? carts,
    StorageFile? fileA,
    StorageFile? fileB,
    List<StorageFile>? filesA,
    List<StorageFile>? filesB,
  })
  get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? profile = Helper.unspecified,
        Object? strList = Helper.unspecified,
        Object? intMap = Helper.unspecified,
        Object? listIntMap = Helper.unspecified,
        Object? point = Helper.unspecified,
        Object? score = Helper.unspecified,
        Object? cartA = Helper.unspecified,
        Object? cartB = Helper.unspecified,
        Object? carts = Helper.unspecified,
        Object? fileA = Helper.unspecified,
        Object? fileB = Helper.unspecified,
        Object? filesA = Helper.unspecified,
        Object? filesB = Helper.unspecified,
      }) => User(id: this.id)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?
        ..profile = identical(profile, Helper.unspecified)
            ? this.profile
            : profile as String?
        ..strList = identical(strList, Helper.unspecified)
            ? switch (this.strList) {
                final v0? => [...v0],
                null => null,
              }
            : strList as List<String>?
        ..intMap = identical(intMap, Helper.unspecified)
            ? switch (this.intMap) {
                final v0? => {...v0},
                null => null,
              }
            : intMap as Map<String, int>?
        ..listIntMap = identical(listIntMap, Helper.unspecified)
            ? switch (this.listIntMap) {
                final v0? => [
                  for (final e0 in v0) {...e0},
                ],
                null => null,
              }
            : listIntMap as List<Map<String, int>>?
        ..point = identical(point, Helper.unspecified)
            ? switch (this.point) {
                final v0? => v0.copy(),
                null => null,
              }
            : point as Increment<int>?
        ..score = identical(score, Helper.unspecified)
            ? switch (this.score) {
                final v0? => v0.copy(),
                null => null,
              }
            : score as Increment<double>?
        ..cartA = identical(cartA, Helper.unspecified)
            ? switch (this.cartA) {
                final v0? => CartCopyWithExtension(v0).copyWith(),
                null => null,
              }
            : cartA as Cart?
        ..cartB = identical(cartB, Helper.unspecified)
            ? switch (this.cartB) {
                final v0? => CartCopyWithExtension(v0).copyWith(),
                null => null,
              }
            : cartB as Cart?
        ..carts = identical(carts, Helper.unspecified)
            ? switch (this.carts) {
                final v0? => [
                  for (final e0 in v0) CartCopyWithExtension(e0).copyWith(),
                ],
                null => null,
              }
            : carts as List<Cart>?
        ..fileA = identical(fileA, Helper.unspecified)
            ? switch (this.fileA) {
                final v0? => v0.copy(),
                null => null,
              }
            : fileA as StorageFile?
        ..fileB = identical(fileB, Helper.unspecified)
            ? switch (this.fileB) {
                final v0? => v0.copy(),
                null => null,
              }
            : fileB as StorageFile?
        ..filesA = identical(filesA, Helper.unspecified)
            ? switch (this.filesA) {
                final v0? => [for (final e0 in v0) e0.copy()],
                null => null,
              }
            : filesA as List<StorageFile>?
        ..filesB = identical(filesB, Helper.unspecified)
            ? switch (this.filesB) {
                final v0? => [for (final e0 in v0) e0.copy()],
                null => null,
              }
            : filesB as List<StorageFile>?
        ..dummyName = this.dummyName
        ..dummyAge = this.dummyAge;
}
