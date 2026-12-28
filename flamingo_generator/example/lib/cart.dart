import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'cart.flamingo.dart';

class Cart extends Model {
  Cart({super.values});

  @Field()
  String? itemA;

  @Field()
  int? itemB;

  @Field()
  double? itemC;

  @Field()
  Timestamp? itemAt;

  /// The initial value is used when the value does not exist in Firestore.
  @Field()
  bool isItem = true;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
