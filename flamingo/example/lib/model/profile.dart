import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

import 'address.dart';

part 'profile.flamingo.dart';

/// A sample of the fields which cannot be null.
///
/// The initial value is used when the value does not exist in Firestore.
class Profile extends Document<Profile> {
  Profile({super.id, super.snapshot, super.values, super.collectionRef});

  @Field()
  String name = 'no name';

  @Field()
  bool isEnabled = false;

  @Field()
  int level = 1;

  @Field()
  double rate = 0.5;

  @Field()
  Timestamp startAt = Timestamp(0, 0);

  @Field()
  List<String> tags = [];

  @Field()
  Map<String, int> scores = {'first': 0};

  @ModelField()
  Address address = Address(country: 'japan');

  @ModelField()
  List<Address> histories = [];

  @StorageField()
  List<StorageFile> files = [];

  /// `isWriteNotNull: false` writes null into Firestore.
  @ModelField(isWriteNotNull: false)
  Address? office;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
