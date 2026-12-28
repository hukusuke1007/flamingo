# Example

Annotate the fields of `Document` and `Model`.

`lib/address.dart`

```dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'address.flamingo.dart';

class Address extends Model {
  Address({this.country, super.values});

  @Field()
  String? country;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

`lib/user.dart`

```dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

import 'address.dart';

part 'user.flamingo.dart';

class User extends Document<User> {
  User({super.id, super.snapshot, super.values, super.collectionRef}) {
    counter = Counter(this, UserKey.counter.value, 10);
  }

  @Field()
  String? name;

  /// The initial value is used when the value does not exist in Firestore.
  @Field()
  List<String> tags = [];

  /// Null is also written in Firestore.
  @Field(isWriteNotNull: false)
  Timestamp? birthday;

  @ModelField()
  Address? address;

  /// The field name in Firestore is `image`.
  @StorageField(folderName: 'image')
  StorageFile? file;

  @SubCollection()
  late Counter counter;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

Generate the code by [flamingo_generator](https://pub.dev/packages/flamingo_generator).

```sh
dart run build_runner build
```

Use the generated code.

```dart
final user = User()
  ..name = 'hoge'
  ..address = Address(country: 'japan');
await DocumentAccessor().save(user);

print(UserKey.file.value); // image

// The original is not changed.
final copy = user.copyWith(name: 'fuga');
```

See also [the example of flamingo_generator](https://github.com/hukusuke1007/flamingo/tree/master/flamingo_generator/example) and [the example app of flamingo](https://github.com/hukusuke1007/flamingo/tree/master/flamingo/example).
