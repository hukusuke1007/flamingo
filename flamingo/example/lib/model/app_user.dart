import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'app_user.flamingo.dart';

class AppUser extends Document<AppUser> {
  AppUser({
    super.id,
    super.snapshot,
    super.values,
  }) : super(
         collectionRef: Flamingo.instance.rootReference.collection('app_users'),
       );

  @Field()
  String? name;
  @Field()
  String? username;
  @Field()
  String? firstName;
  @Field()
  String? lastName;
  @Field()
  String? email;
  @Field()
  String? phoneNumber;
  @Field()
  String? photoUrl;

  @Field()
  Increment<int> newMessagesCount = Increment<int>();

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);

  /// Call after create, update, delete.
  @override
  void onCompleted(ExecuteType executeType) {
    newMessagesCount = newMessagesCount.onRefresh();
  }
}
