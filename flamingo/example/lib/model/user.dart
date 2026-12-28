import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';
import 'package:flamingo_example/model/setting.dart';

part 'user.flamingo.dart';

class User extends Document<User> {
  User({
    super.id,
    super.snapshot,
    super.values,
    super.collectionRef,
  }) {
    setting = Collection(this, UserKey.setting.value);
  }

  /// The class name is changed by the release build for web and `--obfuscate`.
  @override
  String get modelName => 'user';

  @Field()
  String? name;

  @Field()
  String? note;

  @Field()
  Timestamp? editAt;

  @Field()
  Timestamp? clearAt;

  @Field()
  bool? isValue = false;

  @SubCollection()
  late Collection<Setting> setting;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);

  /// For completed create, update, delete.
  @override
  void onCompleted(ExecuteType executeType) {
    print('onCompleted $executeType');
  }

  void log() {
    print('User $modelName $id ${reference.path} ${toData()} ');
  }
}
