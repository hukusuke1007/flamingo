# flamingo_generator

Automatically generate code for converting JSON of [flamingo](https://pub.dev/packages/flamingo) by annotating Dart classes.

## Installation

```yaml
dependencies:
  flamingo:
  flamingo_annotation:

dev_dependencies:
  build_runner:
  flamingo_generator:
```

## Usage

Add the part directive and annotations.

```dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

import 'cart.dart';
import 'item.dart';

part 'user.flamingo.dart';

class User extends Document<User> {
  User({super.id, super.snapshot, super.values}) {
    item = Collection(this, UserKey.item.value);
  }

  @Field()
  String? name;

  /// The initial value is used when the value does not exist in Firestore.
  @Field()
  bool isEnabled = false;

  /// Null is written into Firestore.
  @Field(isWriteNotNull: false)
  String? profile;

  @Field()
  Map<String, int>? intMap;

  @Field()
  Increment<int> point = Increment<int>();

  @ModelField()
  Cart? cart;

  @ModelField()
  List<Cart>? carts;

  @StorageField(folderName: 'image')
  StorageFile? file;

  @SubCollection()
  late Collection<Item> item;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

Execute build_runner.

```sh
dart run build_runner build
```

`user.flamingo.dart` is generated. It has the code to convert the model, the keys of the fields such as `UserKey.name.value`, and `copyWith`.

```dart
// The original is not changed. The lists, the maps and the models are also copied.
final copy = user.copyWith(name: 'hoge');

// Null clears the value.
final cleared = user.copyWith(name: null);
```

`copyWith` is not generated in some cases, such as for an abstract class. The reason is written in the generated file. `copy_with: false` of `build.yaml` disables it. See [the details](https://github.com/hukusuke1007/flamingo#copy-a-model).

See [the example](https://github.com/hukusuke1007/flamingo/tree/master/flamingo_generator/example).

## build.yaml

To limit the target files, add `generate_for` to `build.yaml` in the root of the project. It does not work in `pubspec.yaml`.

```yaml
targets:
  $default:
    builders:
      flamingo_generator|field_value_generator:
        generate_for:
          include:
            - lib/model/**.dart
```
