import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'point.flamingo.dart';

class Point extends Document<Point> {
  Point({
    super.id,
    super.snapshot,
    super.values,
    super.collectionRef,
  });

  @Field()
  int? pointInt;

  @Field()
  double? pointDouble;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);

  void log() {
    print('Point $id $pointInt $pointDouble');
  }
}
