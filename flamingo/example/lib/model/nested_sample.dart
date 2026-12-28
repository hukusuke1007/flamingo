import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'nested_sample.flamingo.dart';

/// Collections in a map, and the types which Firestore does not return.
class NestedSample extends Document<NestedSample> {
  NestedSample({super.id, super.collectionRef});

  @Field()
  Map<String, double> doubles = {};

  @Field()
  Map<String, List<int>>? listMap;

  @Field()
  Map<String, Map<String, double?>> mapMap = {};

  @Field()
  List<Map<String, List<String>>>? listMapList;

  @Field()
  Set<String> tags = {};

  @Field()
  DateTime? date;

  @Field()
  Map<String, List<DateTime>>? dates;

  /// Not changed if it does not exist in Firestore.
  @Field()
  late String name;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
