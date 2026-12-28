/// Annotations for the fields of `Document` and `Model` of
/// [flamingo](https://pub.dev/packages/flamingo).
///
/// [flamingo_generator](https://pub.dev/packages/flamingo_generator) generates
/// the code which converts the annotated fields to and from the data of
/// Firestore.
///
/// ```dart
/// class User extends Document<User> {
///   @Field()
///   String? name;
///
///   @ModelField()
///   Address? address;
///
///   @StorageField()
///   StorageFile? image;
///
///   @SubCollection()
///   late Collection<Item> items;
/// }
/// ```
library;

export 'src/annotations.dart';
