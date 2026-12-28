# flamingo_annotation

Annotations for the models of [flamingo](https://pub.dev/packages/flamingo), which is a Firebase Firestore model framework library.

[flamingo_generator](https://pub.dev/packages/flamingo_generator) generates the code to convert and copy the models from the annotated fields.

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

| Annotation | Field |
| --- | --- |
| `@Field()` | The value which can be written in Firestore as it is, such as `String`, `int`, `List`, `Map`, `Timestamp` and `Increment` |
| `@ModelField()` | `Model` or `List` of `Model` |
| `@StorageField()` | `StorageFile` or `List<StorageFile>` |
| `@SubCollection()` | `Collection` or `Counter`. Only the key is generated |

```dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'user.flamingo.dart';

class User extends Document<User> {
  User({super.id, super.snapshot, super.values, super.collectionRef});

  @Field()
  String? name;

  /// Null is also written in Firestore.
  @Field(isWriteNotNull: false)
  String? profile;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

Execute build_runner to generate `user.flamingo.dart`.

```sh
dart run build_runner build
```

### Options

| Option | Annotation | Default | |
| --- | --- | --- | --- |
| `isWriteNotNull` | `Field`, `ModelField`, `StorageField` | `true` | `false` also writes null |
| `folderName` | `StorageField` | The field name | The field name in Firestore, which can be used as the folder name in Cloud Storage |
| `isSetNull` | `StorageField` | `true` | `false` deletes the field in Firestore instead of writing null when the file is deleted |

See [the example](https://github.com/hukusuke1007/flamingo/tree/master/flamingo_annotation/example/example.md) and [the documentation of flamingo](https://github.com/hukusuke1007/flamingo).
