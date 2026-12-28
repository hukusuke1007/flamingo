// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'cart.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum CartKey { itemA, itemB, itemC, itemAt, isItem }

extension CartKeyExtension on CartKey {
  String get value {
    switch (this) {
      case CartKey.itemA:
        return 'itemA';
      case CartKey.itemB:
        return 'itemB';
      case CartKey.itemC:
        return 'itemC';
      case CartKey.itemAt:
        return 'itemAt';
      case CartKey.isItem:
        return 'isItem';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Cart doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'itemA', doc.itemA);
  Helper.writeNotNull(data, 'itemB', doc.itemB);
  Helper.writeNotNull(data, 'itemC', doc.itemC);
  Helper.writeNotNull(data, 'itemAt', doc.itemAt);
  Helper.writeNotNull(data, 'isItem', doc.isItem);

  return data;
}

/// For load data
void _$fromData(Cart doc, Map<String, dynamic> data) {
  doc.itemA = Helper.valueFromKey<String?>(data, 'itemA', defaultValue: null);
  doc.itemB = Helper.valueFromKey<int?>(data, 'itemB', defaultValue: null);
  doc.itemC = Helper.valueFromKey<double?>(data, 'itemC', defaultValue: null);
  if (data['itemAt'] is Map) {
    doc.itemAt = Helper.timestampFromMap(data, 'itemAt');
  } else {
    doc.itemAt = Helper.valueFromKey<Timestamp?>(
      data,
      'itemAt',
      defaultValue: null,
    );
  }

  doc.isItem = Helper.valueFromKey<bool>(data, 'isItem', defaultValue: true);
}

extension CartCopyWithExtension on Cart {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Cart Function({
    String? itemA,
    int? itemB,
    double? itemC,
    Timestamp? itemAt,
    bool isItem,
  })
  get copyWith =>
      ({
        Object? itemA = Helper.unspecified,
        Object? itemB = Helper.unspecified,
        Object? itemC = Helper.unspecified,
        Object? itemAt = Helper.unspecified,
        Object? isItem = Helper.unspecified,
      }) => Cart()
        ..itemA = identical(itemA, Helper.unspecified)
            ? this.itemA
            : itemA as String?
        ..itemB = identical(itemB, Helper.unspecified)
            ? this.itemB
            : itemB as int?
        ..itemC = identical(itemC, Helper.unspecified)
            ? this.itemC
            : itemC as double?
        ..itemAt = identical(itemAt, Helper.unspecified)
            ? this.itemAt
            : itemAt as Timestamp?
        ..isItem = identical(isItem, Helper.unspecified)
            ? this.isItem
            : isItem as bool;
}
