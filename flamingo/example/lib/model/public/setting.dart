import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'setting.flamingo.dart';

class Setting extends Document<Setting> {
  Setting({
    super.id,
    super.snapshot,
    super.values,
    super.collectionRef,
  });

  @Field()
  bool? isEnable;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);

  void log() {
    print('$id $isEnable $createdAt $updatedAt');
  }
}
