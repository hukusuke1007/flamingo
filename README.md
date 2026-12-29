# Flamingo

[![pub package](https://img.shields.io/pub/v/flamingo.svg)](https://pub.dev/packages/flamingo)
[![CI](https://github.com/hukusuke1007/flamingo/actions/workflows/flutter.yaml/badge.svg?branch=master)](https://github.com/hukusuke1007/flamingo/actions/workflows/flutter.yaml?query=branch%3Amaster)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/hukusuke1007/flamingo/blob/master/LICENSE)

Flamingo is a model framework for Cloud Firestore and Cloud Storage in Flutter. Write a class with annotations, and read and write it as a document with types.

[日本語ドキュメント](https://github.com/hukusuke1007/flamingo/blob/master/README_ja.md)

```dart
final documentAccessor = DocumentAccessor();

final user = User()..name = 'hoge';
await documentAccessor.save(user);

final loaded = await documentAccessor.load<User>(User(id: user.id));
print(loaded?.name); // hoge
```

- **Typed models:** the code to convert the data, the field keys and `copyWith` are generated.
- **Reading and writing:** documents, batches, transactions and the cache.
- **Lists:** paging, and paging with real-time updates.
- **Files:** upload to Cloud Storage, and save the information in the document.
- **Counters:** increments on the server, and distributed counters.

## Contents

- [Getting started](#getting-started)
- [Models](#models)
- [Read and write](#read-and-write)
- [Lists](#lists)
- [Real-time updates](#real-time-updates)
- [Nested models](#nested-models)
- [Sub collections](#sub-collections)
- [Files](#files)
- [Increment](#increment)
- [Distributed counter](#distributed-counter)
- [Test with the emulators](#test-with-the-emulators)
- [Upgrade](#upgrade)

## Getting started

Flutter 3.44 or later is required. Android, iOS, macOS, web and Windows are supported. The tests run on Android, iOS and web.

### 1. Install

[Add Firebase to your Flutter app](https://firebase.google.com/docs/flutter/setup), and add the packages.

```sh
flutter pub add flamingo flamingo_annotation dev:build_runner dev:flamingo_generator
```

| Package | |
| --- | --- |
| [flamingo](https://pub.dev/packages/flamingo) | The library. It also exports cloud_firestore and firebase_storage |
| [flamingo_annotation](https://pub.dev/packages/flamingo_annotation) | The annotations for the fields |
| [flamingo_generator](https://pub.dev/packages/flamingo_generator) | Generates the code from the annotations |

### 2. Initialize

`firebase_options.dart` is created by `flutterfire configure`.

```dart
import 'package:flamingo/flamingo.dart';
import 'package:flutter/widgets.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Flamingo.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}
```

If you specify `rootPath`, the collections of the models are created under the document, such as `version/1/user/{id}` by `rootPath: 'version/1'`. It is not used for `collectionPath` and `documentPath`, which are the paths from the root of Firestore.

### 3. Create a model

Write one model in a file.

```dart
// user.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'user.flamingo.dart';

class User extends Document<User> {
  User({super.id, super.snapshot, super.values, super.collectionRef});

  @override
  String get modelName => 'user';

  @Field()
  String? name;

  @Field()
  List<String> tags = [];

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

### 4. Generate the code

```sh
dart run build_runner build
```

`user.flamingo.dart` is created. It is necessary to run this again after you change the model.

## Models

### Annotations

| Annotation | Field |
| --- | --- |
| `@Field()` | `String`, `int`, `double`, `bool`, `Timestamp`, `DateTime`, `List`, `Set` and `Map` of them, and [`Increment`](#increment) |
| `@ModelField()` | [Nested models](#nested-models) |
| `@StorageField()` | [Files](#files) |
| `@SubCollection()` | [Sub collections](#sub-collections) and [distributed counters](#distributed-counter). Only the key is generated |

The keys of the fields are generated as an enum. Use them for queries.

```dart
final query = User().collectionRef.where(UserKey.name.value, isEqualTo: 'hoge');
```

### Null and initial values

| | |
| --- | --- |
| The value does not exist in Firestore | The field becomes null. If the type is not nullable, it becomes the initial value, such as `[]` of `List<String> tags = [];`. The field is not changed if the initial value is given by the constructor or is a static member of the class |
| The field is null when you save it | It is **not** written, so the value in Firestore remains. To write null, use `@Field(isWriteNotNull: false)` |

### Collection name

A model is saved in the collection of `modelName`. The default is the class name in lower case, but the class name is changed by the release build for web and `--obfuscate`. Override `modelName` to support them. Otherwise `UnsupportedError` is thrown in those builds.

The constructor can also specify the reference.

| Argument | Reference |
| --- | --- |
| `id` | The document of the ID. It is generated automatically if it is omitted |
| `collectionRef`, `collectionPath` | The document in the collection |
| `documentPath` | The document of the path |

```dart
final user = User(id: 'userId');
print(user.documentPath); // user/userId
print(user.collectionPath); // user
```

### Copy a model

The fields are mutable. Use `copyWith`, which is generated for each model, to get a changed copy without affecting the original.

```dart
final user = User()
  ..name = 'hoge'
  ..tags = ['a'];

final copy = user.copyWith(name: 'fuga');
copy.tags.add('b');

print(user.name); // hoge
print(user.tags); // [a]
print(copy.id == user.id); // true

// Null clears the value of the copy.
final cleared = user.copyWith(name: null);
```

- Lists, sets, maps, `Model`, `Increment` and `StorageFile` in the annotated fields are also copied. A nested model is copied as the declared type, so the fields which its subclass adds are lost.
- The type arguments of the lists and the maps in `dynamic` and `Object` are not kept. For example, `List<String>` becomes `List<dynamic>`.
- The copy refers to the same document, and takes over `createdAt` and `updatedAt`. `Flamingo.initializeApp` is necessary before you copy `Document`, because the reference is used.
- The fields without the annotation are also copied, except `late` fields and the private fields of a superclass in another file. The models in them are shared with the original.
- `final` fields are taken over by the constructor (`this.name`). Those with the initial value, such as `final items = <String>[];`, are created again. Those which are calculated from the elements of a `final` list, such as `first = tags.first`, are calculated again.
- The annotated `late` fields have to be assigned before you call it.
- `Collection` and `Counter` have to be created in the constructor, because they refer to the document. The count of `Counter` is taken over.
- Saving the copy of `copyWith(name: null)` does not clear the value in Firestore, unless the field has `isWriteNotNull: false`. See [Null and initial values](#null-and-initial-values).

`copyWith` is not generated in the following cases. The reason is written in `*.flamingo.dart`.

- The class is abstract or generic.
- The class does not have an unnamed constructor, or it is a factory.
- The constructor has a required parameter other than the fields (`this.name`), `id`, `documentPath`, `collectionPath` and `collectionRef`.
- The constructor calculates the value of a `final` field from a parameter other than the `final` fields, such as `isNew = id == null`, or assigns a `late final` field. A parameter for `Counter`, such as the number of the shards, is the same.
- The class has another constructor, which can set a different value to a `final` field.
- The file has your own extension of `copyWith` for the class.
- A nested model does not have the generated `copyWith`, or it is not imported. If you import the model by `show`, add the extension, such as `show Address, AddressCopyWithExtension`.

If your own extension in another file conflicts with it, disable the generation by `build.yaml` in the root of your project.

```yaml
targets:
  $default:
    builders:
      flamingo_generator|field_value_generator:
        options:
          copy_with: false
```

### Generate the code faster

Limit the target files by `build.yaml` in the root of your project.

```yaml
targets:
  $default:
    builders:
      flamingo_generator|field_value_generator:
        generate_for:
          include:
            - lib/model/**.dart
```

## Read and write

### A document

```dart
final documentAccessor = DocumentAccessor();

// Save
final user = User()..name = 'hoge';
await documentAccessor.save(user);

// Load. It is null if the document does not exist.
final loaded = await documentAccessor.load<User>(User(id: user.id));

// Update
user.name = 'fuga';
await documentAccessor.update(user);

// Delete
await documentAccessor.delete(user);
```

| | `save` | `update` |
| --- | --- | --- |
| The document does not exist | Creates it | Throws an error |
| The fields which are not written | Remain | Remain |
| Maps and nested models | Merged. The keys which you removed remain, unless the map becomes empty | Replaced |
| `createdAt` | Set if the instance does not have it. Load the existing document before you save it | Not changed |
| `updatedAt` | Set | Set |

To write only some of the fields, use the keys.

```dart
await documentAccessor.updateRaw(
  <String, dynamic>{UserKey.name.value: 'fuga'},
  user.reference,
  isTimestamp: true, // Updates updatedAt.
);
```

### Cache

```dart
// The cache, or the server if it is not cached.
final cached = await documentAccessor.loadCache<User>(User(id: 'userId'));

// Show the cache first, and the latest data after that.
final latest = await documentAccessor.load<User>(
  User(id: 'userId'),
  fromCache: (cache) => print(cache?.name),
);
print(latest?.name);
```

### Batch

All of the writes succeed or fail together.

```dart
final batch = Batch()
  ..save(User()..name = 'hoge')
  ..update(user)
  ..delete(User(id: 'userId'));
await batch.commit();
```

If you do not commit the batch after adding documents, call `discard`. It restores `createdAt`, `updatedAt` and [`Increment`](#increment) of the documents.

Override `onCompleted` of the model to do something after the commit. It is also called by `DocumentAccessor`.

### Transaction

```dart
await RunTransaction.scope<void>((transaction) async {
  final snapshot = await transaction.get(user.reference);
  final current = User(snapshot: snapshot);
  transaction.update(user.reference, <String, dynamic>{
    UserKey.name.value: '${current.name}!',
  });
});
```

This is the transaction of cloud_firestore, so `createdAt`, `updatedAt` and `onCompleted` are not handled.

## Lists

### Paging

`CollectionPaging` loads the documents of a query page by page.

```dart
final paging = CollectionPaging<User>(
  query: User().collectionRef.orderBy('createdAt', descending: true),
  limit: 20,
  decode: (snapshot) => User(snapshot: snapshot),
);

final users = await paging.load();

// The next page. It is empty if there are no more documents, or if load is called
// again before it is completed.
users.addAll(await paging.loadMore());
```

`load` also accepts `fromCache`. For a collection group, use `firestoreInstance.collectionGroup('user')` as the query.

[Example](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/example/lib/collection_paging_page.dart)

### Paging with real-time updates

`CollectionPagingListener` updates the loaded pages in real time.

```dart
final listener = CollectionPagingListener<User>(
  query: User().collectionRef.orderBy('updatedAt', descending: true),
  initialLimit: 20,
  pagingLimit: 20,
  decode: (snapshot) => User(snapshot: snapshot),
);

// All of the loaded documents.
listener.data.listen(
  (users) => print(users.length),
  onError: (Object error) => print(error),
);

// The changes of the documents.
listener.docChanges.listen((changes) {
  for (final change in changes) {
    print('${change.doc.id} ${change.docChange.type}');
  }
});

listener.fetch();
listener.loadMore();

// When you do not need it any more.
await listener.dispose();
```

- `data` is a `ValueStream` of [rxdart](https://pub.dev/packages/rxdart), so it can be used in `StreamBuilder` with `initialData: listener.data.value`.
- The errors of Firestore, such as `permission-denied`, and `decode` are added to `data`.
- `loadMore` is ignored while a page is loading, and if `hasMore` is false.
- The documents which are already loaded are notified as `added` in `docChanges` again after `loadMore`.

[Example](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/example/lib/collection_paging_listener_page.dart)

### Query of cloud_firestore

The classes of cloud_firestore can be used as they are.

```dart
final snapshot = await User().collectionRef.limit(20).get();
final users = snapshot.docs.map((doc) => User(snapshot: doc)).toList();
```

## Real-time updates

```dart
final subscription = user.reference.snapshots().listen((snapshot) {
  if (snapshot.exists) {
    print(User(snapshot: snapshot).name);
  }
});

await subscription.cancel();
```

## Nested models

A class which extends `Model` is saved as a map in the document. The constructor must accept `values`.

```dart
// address.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'address.flamingo.dart';

class Address extends Model {
  Address({this.postCode, this.country, super.values});

  @Field()
  String? postCode;

  @Field()
  String? country;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

```dart
// owner.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

import 'address.dart';

part 'owner.flamingo.dart';

class Owner extends Document<Owner> {
  Owner({super.id, super.snapshot, super.values, super.collectionRef});

  @override
  String get modelName => 'owner';

  @ModelField()
  Address? address;

  @ModelField()
  List<Address> histories = [];

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

```dart
final owner = Owner()
  ..address = Address(postCode: '0000', country: 'japan')
  ..histories = [Address(country: 'usa')];
await documentAccessor.save(owner);
```

The document is as follows.

```json
{
  "address": { "postCode": "0000", "country": "japan" },
  "histories": [{ "country": "usa" }],
  "createdAt": "2026-01-01T00:00:00Z",
  "updatedAt": "2026-01-01T00:00:00Z"
}
```

## Sub collections

Create `Collection` in the constructor of the parent. The key is used as the collection name.

```dart
// ranking.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

import 'count.dart';

part 'ranking.flamingo.dart';

class Ranking extends Document<Ranking> {
  Ranking({super.id, super.snapshot, super.values, super.collectionRef}) {
    count = Collection(this, RankingKey.count.value);
  }

  @override
  String get modelName => 'ranking';

  @Field()
  String? title;

  @SubCollection()
  late Collection<Count> count;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

`Count` is a usual document which accepts `collectionRef`. Specify the reference of the sub collection to save it.

```dart
final ranking = Ranking(id: '20260101')..title = 'userRanking';
final count = Count(collectionRef: ranking.count.ref)
  ..userId = 'userId'
  ..count = 10;

final batch = Batch()
  ..save(ranking)
  ..save(count); // ranking/20260101/count/{id}
await batch.commit();

final snapshot = await ranking.count.ref.get();
final counts = snapshot.docs.map((doc) => Count(snapshot: doc)).toList();
```

Deleting a document does not delete its sub collections.

## Files

`Storage` uploads a file to Cloud Storage, and `StorageFile` has the information such as the path and the URL.

```dart
// post.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'post.flamingo.dart';

class Post extends Document<Post> {
  Post({super.id, super.snapshot, super.values, super.collectionRef});

  @override
  String get modelName => 'post';

  @StorageField()
  StorageFile? file;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

`saveWithDoc` uploads the file, and saves the information in the field of the document.

```dart
final storage = Storage();
final post = Post();

final storageFile = await storage.saveWithDoc(
  post.reference,
  PostKey.file.value,
  File('image.png'), // dart:io
  mimeType: mimeTypePng,
);
print(storageFile.url);

// Deletes the file and the field.
await storage.deleteWithDoc(post.reference, PostKey.file.value, storageFile);
```

To save it with other fields, use `save`, which only uploads the file.

```dart
post.file = await storage.save(
  '${post.documentPath}/${PostKey.file.value}',
  File('image.png'),
  mimeType: mimeTypePng,
  metadata: {'key': 'value'}, // Saved in Cloud Storage.
  additionalData: <String, dynamic>{'width': 100}, // Saved in Firestore.
);
await documentAccessor.save(post);

await storage.delete(post.file!);
await documentAccessor.update(post);
```

On web, use `saveBlob` and `saveBlobWithDoc`, because `File` of dart:io does not work.

To get the progress of the upload, call `fetch` before it.

```dart
storage.fetch();
storage.uploader.listen((snapshot) {
  print('${snapshot.bytesTransferred} / ${snapshot.totalBytes}');
});

// When you do not need it any more.
storage.dispose();
```

## Increment

`Increment` adds a value on the server, so it is correct even if two or more clients update it at the same time.

```dart
// credit_card.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'credit_card.flamingo.dart';

class CreditCard extends Document<CreditCard> {
  CreditCard({super.id, super.snapshot, super.values, super.collectionRef});

  @override
  String get modelName => 'creditcard';

  @Field()
  Increment<int> point = Increment<int>();

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

```dart
final card = CreditCard()..point.incrementValue = 10;
await documentAccessor.save(card);
print(card.point.value); // 10

card.point.incrementValue = -1;
print(card.point.promisedValue); // 9. The value after the update.
await documentAccessor.update(card);
print(card.point.value); // 9

// Reset to 0.
card.point.isClearValue = true;
await documentAccessor.update(card);
```

To change only the field, use `increment` of `DocumentAccessor`.

```dart
await documentAccessor.increment<int>(
  card.point,
  card.reference,
  fieldName: CreditCardKey.point.value,
  value: 10,
);
```

- `incrementValue` is moved to the batch when you save the document, so it is not added twice even if you save it again before the completion. It is restored if the save fails, or by `discard` of `Batch`.
- If you write the same model to two or more documents, add them to one `Batch`. If you use a separate `Batch` for each document and only some of them fail, `incrementValue` is not restored.
- `isClearValue` also clears `incrementValue`. If you set `incrementValue` after that, the value becomes it.
- In a transaction, call `card.point.onRefresh()` after it succeeds, because `value` is updated only by `Batch` and `DocumentAccessor`.
- Use it in `Document`, not in `Model`. `update` replaces the whole map of `Model`, so the value before the increment is lost.
- The reset writes 0 regardless of the value on the server, so the increments of other clients at the same time can be lost.

## Distributed counter

A document can't be updated very frequently. `DistributedCounter` divides the count into documents (shards). See [the document of Firestore](https://firebase.google.com/docs/firestore/solutions/counters).

```dart
// score.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'score.flamingo.dart';

class Score extends Document<Score> {
  Score({super.id, super.snapshot, super.values, super.collectionRef}) {
    counter = Counter(this, ScoreKey.counter.value, 10); // 10 shards
  }

  @override
  String get modelName => 'score';

  @SubCollection()
  late Counter counter;

  @override
  Map<String, dynamic> toData() => _$toData(this);

  @override
  void fromData(Map<String, dynamic> data) => _$fromData(this, data);
}
```

```dart
final score = Score();
await documentAccessor.save(score);

final distributedCounter = DistributedCounter();

// Call this only once. The count is reset to 0 if the shards exist.
await distributedCounter.create(score.counter);

await distributedCounter.increment(score.counter, count: 1);

final count = await distributedCounter.load(score.counter);
print(count); // 1
```

## Test with the emulators

Use [Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite) and [integration_test](https://docs.flutter.dev/testing/integration-tests). Call `configureEmulator` before using Firestore.

```dart
import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Flamingo.initializeApp();
    await Flamingo.configureEmulator(firestorePort: 8080, storagePort: 9199);
  });

  test('Should save and load the user', () async {
    final documentAccessor = DocumentAccessor();
    final user = User()..name = 'hoge';
    await documentAccessor.save(user);

    final loaded = await documentAccessor.load<User>(User(id: user.id));
    expect(loaded?.name, 'hoge');
  });
}
```

```sh
firebase emulators:exec "flutter test integration_test -d <device id>"
```

The emulator of Cloud Storage uses HTTP, so set `android:usesCleartextTraffic="true"` in [AndroidManifest.xml for debug](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/example/android/app/src/debug/AndroidManifest.xml) on Android.

[The example app](https://github.com/hukusuke1007/flamingo/tree/master/flamingo/example) and [its tests](https://github.com/hukusuke1007/flamingo/tree/master/flamingo/example/integration_test) work with the emulators, without a Firebase project.

## Upgrade

Upgrade the three packages together, and generate the code again.

```sh
flutter pub upgrade --major-versions flamingo flamingo_annotation flamingo_generator
dart run build_runner build
```

The main changes from 4.x to 5.0 are as follows. See [CHANGELOG](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/CHANGELOG.md) for the others.

- Override `modelName` if you release the app for web or with `--obfuscate`.
- `snapshot` and `values` of the models are removed. If you need the snapshot, keep it by yourself. If you keep it in a field of the model, do not make the field `final`, so that `copyWith` can take it over.
- `onCompleted` for `Increment` is not necessary. Remove it.
- `copyWith` is generated. If you have your own extension of `copyWith`, see [Copy a model](#copy-a-model).
