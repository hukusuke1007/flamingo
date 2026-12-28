// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'shop.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum ShopKey { name, cart, carts }

extension ShopKeyExtension on ShopKey {
  String get value {
    switch (this) {
      case ShopKey.name:
        return 'name';
      case ShopKey.cart:
        return 'cart';
      case ShopKey.carts:
        return 'carts';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Shop doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);
  Helper.writeModelNotNull(data, 'cart', doc.cart);
  Helper.writeModelListNotNull(data, 'carts', doc.carts);

  return data;
}

/// For load data
void _$fromData(Shop doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
  final cartValue = Helper.valueMapFromKey<String, dynamic>(data, 'cart');
  if (cartValue != null) {
    doc.cart = Cart(values: cartValue);
  } else {
    doc.cart = null;
  }

  final cartsValue = Helper.valueMapListFromKey<String, dynamic>(data, 'carts');
  if (cartsValue != null) {
    doc.carts = cartsValue.map((d) => Cart(values: d)).toList();
  } else {
    doc.carts = null;
  }
}

extension ShopCopyWithExtension on Shop {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// Changing the copy does not affect the original, because the lists, the
  /// maps and the models in it are also copied.
  Shop Function({String? name, Cart? cart, List<Cart>? carts}) get copyWith =>
      ({
        Object? name = Helper.unspecified,
        Object? cart = Helper.unspecified,
        Object? carts = Helper.unspecified,
      }) => Shop(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..name = identical(name, Helper.unspecified)
            ? this.name
            : name as String?
        ..cart = identical(cart, Helper.unspecified)
            ? switch (this.cart) {
                final v0? => CartCopyWithExtension(v0).copyWith(),
                null => null,
              }
            : cart as Cart?
        ..carts = identical(carts, Helper.unspecified)
            ? switch (this.carts) {
                final v0? => [
                  for (final e0 in v0) CartCopyWithExtension(e0).copyWith(),
                ],
                null => null,
              }
            : carts as List<Cart>?;
}
