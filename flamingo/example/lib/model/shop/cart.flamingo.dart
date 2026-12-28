// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'cart.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum CartKey { ref, collectionRef }

extension CartKeyExtension on CartKey {
  String get value {
    switch (this) {
      case CartKey.ref:
        return 'ref';
      case CartKey.collectionRef:
        return 'collectionRef';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Cart doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'ref', doc.ref);
  Helper.writeNotNull(data, 'collectionRef', doc.collectionRef);

  return data;
}

/// For load data
void _$fromData(Cart doc, Map<String, dynamic> data) {
  doc.ref = Helper.valueFromKey<String?>(data, 'ref', defaultValue: null);
  doc.collectionRef = Helper.valueFromKey<String?>(
    data,
    'collectionRef',
    defaultValue: null,
  );
}

extension CartCopyWithExtension on Cart {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Cart Function({String? ref, String? collectionRef}) get copyWith =>
      ({
        Object? ref = Helper.unspecified,
        Object? collectionRef = Helper.unspecified,
      }) => Cart()
        ..ref = identical(ref, Helper.unspecified) ? this.ref : ref as String?
        ..collectionRef = identical(collectionRef, Helper.unspecified)
            ? this.collectionRef
            : collectionRef as String?;
}
