import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

import 'cart.dart';

part 'shop.flamingo.dart';

class Shop extends Document<Shop> {
  Shop({
    super.id,
    super.documentPath,
    super.collectionPath,
    super.snapshot,
    super.values,
    super.collectionRef,
  });

  @Field()
  String? name;

  @ModelField()
  Cart? cart;

  @ModelField()
  List<Cart>? carts;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
