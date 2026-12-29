# Flamingo

[![pub package](https://img.shields.io/pub/v/flamingo.svg)](https://pub.dev/packages/flamingo)
[![CI](https://github.com/hukusuke1007/flamingo/actions/workflows/flutter.yaml/badge.svg?branch=master)](https://github.com/hukusuke1007/flamingo/actions/workflows/flutter.yaml?query=branch%3Amaster)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/hukusuke1007/flamingo/blob/master/LICENSE)

Flamingoは、FlutterでCloud FirestoreとCloud Storageを扱うためのモデルフレームワークです。アノテーションを付けたクラスを書くと、型の付いたドキュメントとして読み書きできます。

[English](https://github.com/hukusuke1007/flamingo/blob/master/README.md)

```dart
final documentAccessor = DocumentAccessor();

final user = User()..name = 'hoge';
await documentAccessor.save(user);

final loaded = await documentAccessor.load<User>(User(id: user.id));
print(loaded?.name); // hoge
```

- **型の付いたモデル:** データの変換、フィールドのキー、`copyWith` のコードを生成します。
- **読み書き:** ドキュメント単位の操作、バッチ、トランザクション、キャッシュに対応しています。
- **一覧:** ページングと、リアルタイムに更新されるページングができます。
- **ファイル:** Cloud Storageへアップロードし、その情報をドキュメントに保存します。
- **カウンター:** サーバー側での加算と、分散カウンターが使えます。

## 目次

- [はじめに](#はじめに)
- [モデル](#モデル)
- [読み書き](#読み書き)
- [一覧の取得](#一覧の取得)
- [リアルタイム更新](#リアルタイム更新)
- [ネストしたモデル](#ネストしたモデル)
- [サブコレクション](#サブコレクション)
- [ファイル](#ファイル)
- [Increment](#increment)
- [分散カウンター](#分散カウンター)
- [エミュレータでのテスト](#エミュレータでのテスト)
- [アップグレード](#アップグレード)

## はじめに

Flutter 3.44以降が必要です。Android、iOS、macOS、Web、Windowsに対応しています。テストはAndroid、iOS、Webで実行しています。

### 1. インストール

[FlutterアプリにFirebaseを追加](https://firebase.google.com/docs/flutter/setup?hl=ja)してから、パッケージを追加します。

```sh
flutter pub add flamingo flamingo_annotation dev:build_runner dev:flamingo_generator
```

| パッケージ | |
| --- | --- |
| [flamingo](https://pub.dev/packages/flamingo) | ライブラリ本体。cloud_firestoreとfirebase_storageもexportしています |
| [flamingo_annotation](https://pub.dev/packages/flamingo_annotation) | フィールドに付けるアノテーション |
| [flamingo_generator](https://pub.dev/packages/flamingo_generator) | アノテーションからコードを生成します |

### 2. 初期化

`firebase_options.dart` は `flutterfire configure` で作成されます。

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

`rootPath` を指定すると、モデルのコレクションがそのドキュメントの下に作られます。たとえば `rootPath: 'version/1'` の場合は `version/1/user/{id}` になります。`collectionPath` と `documentPath` はFirestoreのルートからのパスなので、`rootPath` は使われません。

### 3. モデルを作る

1つのファイルに1つのモデルを書きます。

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

### 4. コードを生成する

```sh
dart run build_runner build
```

`user.flamingo.dart` が作成されます。モデルを変更したら、もう一度実行してください。

## モデル

### アノテーション

| アノテーション | フィールド |
| --- | --- |
| `@Field()` | `String`、`int`、`double`、`bool`、`Timestamp`、`DateTime` と、それらの `List`、`Set`、`Map`。[`Increment`](#increment) |
| `@ModelField()` | [ネストしたモデル](#ネストしたモデル) |
| `@StorageField()` | [ファイル](#ファイル) |
| `@SubCollection()` | [サブコレクション](#サブコレクション)と[分散カウンター](#分散カウンター)。キーだけが生成されます |

フィールドのキーはenumとして生成されます。クエリで使ってください。

```dart
final query = User().collectionRef.where(UserKey.name.value, isEqualTo: 'hoge');
```

### nullと初期値

| | |
| --- | --- |
| Firestoreに値が存在しない場合 | フィールドはnullになります。nullを許可しない型の場合は初期値になります。たとえば `List<String> tags = [];` なら `[]` です。初期値をコンストラクタで渡す場合と、初期値がクラスのstaticメンバーの場合は、フィールドは変わりません |
| フィールドがnullのまま保存した場合 | 値は書き込まれ**ません**。Firestoreの値はそのまま残ります。nullを書き込むには `@Field(isWriteNotNull: false)` を使います |

### コレクション名

モデルは `modelName` のコレクションに保存されます。デフォルトはクラス名を小文字にしたものですが、クラス名はWebのリリースビルドと `--obfuscate` で変わります。これらのビルドに対応するには `modelName` をoverrideしてください。overrideしていない場合は `UnsupportedError` になります。

コンストラクタで参照先を指定することもできます。

| 引数 | 参照先 |
| --- | --- |
| `id` | そのIDのドキュメント。省略するとIDが自動で生成されます |
| `collectionRef`、`collectionPath` | そのコレクションのドキュメント |
| `documentPath` | そのパスのドキュメント |

```dart
final user = User(id: 'userId');
print(user.documentPath); // user/userId
print(user.collectionPath); // user
```

### モデルをコピーする

フィールドは書き換え可能です。元のモデルに影響を与えずに変更したい場合は、モデルごとに生成される `copyWith` を使ってください。

```dart
final user = User()
  ..name = 'hoge'
  ..tags = ['a'];

final copy = user.copyWith(name: 'fuga');
copy.tags.add('b');

print(user.name); // hoge
print(user.tags); // [a]
print(copy.id == user.id); // true

// nullを渡すと、コピーの値がnullになります。
final cleared = user.copyWith(name: null);
```

- アノテーションを付けたフィールドの `List`、`Set`、`Map`、`Model`、`Increment`、`StorageFile` は、中身もコピーされます。ネストしたモデルは宣言した型としてコピーされるため、サブクラスで追加したフィールドは失われます。
- `dynamic` と `Object` のフィールドにある `List` と `Map` は、型引数が保たれません。たとえば `List<String>` は `List<dynamic>` になります。
- コピーは同じドキュメントを参照し、`createdAt` と `updatedAt` を引き継ぎます。参照を使うため、`Document` をコピーする前に `Flamingo.initializeApp` が必要です。
- アノテーションのないフィールドもコピーされます。ただし、`late` のフィールドと、別のファイルにある親クラスのprivateフィールドは対象外です。アノテーションのないフィールドにあるモデルは、元のモデルと共有されます。
- `final` のフィールドは、コンストラクタ（`this.name`）で引き継がれます。`final items = <String>[];` のように初期値があるものは、新しく作り直されます。`first = tags.first` のように `final` の `List` の要素から計算するものは、もう一度計算されます。
- アノテーションを付けた `late` のフィールドには、`copyWith` を呼ぶ前に値を入れておく必要があります。
- `Collection` と `Counter` はドキュメントを参照するため、コンストラクタで作成してください。`Counter` のカウントは引き継がれます。
- `copyWith(name: null)` のコピーを保存しても、フィールドに `isWriteNotNull: false` がなければFirestoreの値は消えません。[nullと初期値](#nullと初期値)を参照してください。

次の場合、`copyWith` は生成されません。理由は `*.flamingo.dart` に書き込まれます。

- クラスがabstractまたはジェネリックである
- 名前なしのコンストラクタがない、またはfactoryである
- コンストラクタに、フィールド（`this.name`）と `id`、`documentPath`、`collectionPath`、`collectionRef` 以外の必須の引数がある
- `isNew = id == null` のように、コンストラクタが `final` のフィールド以外の引数から、`final` のフィールドの値を計算している。または、コンストラクタが `late final` のフィールドに代入している。シャード数など、`Counter` に渡す引数も同じです
- 別のコンストラクタがあり、`final` のフィールドに違う値を設定する可能性がある
- 同じファイルに、そのクラスの `copyWith` を自分で書いたextensionがある
- ネストしたモデルに生成された `copyWith` がない、またはimportされていない。モデルを `show` でimportしている場合は、`show Address, AddressCopyWithExtension` のようにextensionも追加してください

別のファイルに自分で書いたextensionと衝突する場合は、プロジェクト直下の `build.yaml` で生成を止められます。

```yaml
targets:
  $default:
    builders:
      flamingo_generator|field_value_generator:
        options:
          copy_with: false
```

### コード生成を速くする

プロジェクト直下の `build.yaml` で対象のファイルを絞ります。

```yaml
targets:
  $default:
    builders:
      flamingo_generator|field_value_generator:
        generate_for:
          include:
            - lib/model/**.dart
```

## 読み書き

### ドキュメント

```dart
final documentAccessor = DocumentAccessor();

// 保存
final user = User()..name = 'hoge';
await documentAccessor.save(user);

// 取得。ドキュメントが存在しない場合はnullになります。
final loaded = await documentAccessor.load<User>(User(id: user.id));

// 更新
user.name = 'fuga';
await documentAccessor.update(user);

// 削除
await documentAccessor.delete(user);
```

| | `save` | `update` |
| --- | --- | --- |
| ドキュメントが存在しない場合 | 作成する | エラーになる |
| 書き込まないフィールド | 残る | 残る |
| `Map` とネストしたモデル | マージする。削除したキーは残る（空になった場合を除く） | 置き換える |
| `createdAt` | インスタンスに値がなければ入る。既存のドキュメントは、読み込んでから保存する | 変わらない |
| `updatedAt` | 入る | 入る |

一部のフィールドだけを書き込むには、キーを使います。

```dart
await documentAccessor.updateRaw(
  <String, dynamic>{UserKey.name.value: 'fuga'},
  user.reference,
  isTimestamp: true, // updatedAtを更新します。
);
```

### キャッシュ

```dart
// キャッシュから取得します。キャッシュがない場合はサーバーから取得します。
final cached = await documentAccessor.loadCache<User>(User(id: 'userId'));

// 先にキャッシュを表示し、その後に最新のデータを取得します。
final latest = await documentAccessor.load<User>(
  User(id: 'userId'),
  fromCache: (cache) => print(cache?.name),
);
print(latest?.name);
```

### バッチ

すべての書き込みが、まとめて成功するか、まとめて失敗します。

```dart
final batch = Batch()
  ..save(User()..name = 'hoge')
  ..update(user)
  ..delete(User(id: 'userId'));
await batch.commit();
```

ドキュメントを追加した後にコミットしない場合は、`discard` を呼んでください。ドキュメントの `createdAt`、`updatedAt`、[`Increment`](#increment) が元に戻ります。

コミットの後に処理をしたい場合は、モデルの `onCompleted` をoverrideします。`DocumentAccessor` を使った場合にも呼ばれます。

### トランザクション

```dart
await RunTransaction.scope<void>((transaction) async {
  final snapshot = await transaction.get(user.reference);
  final current = User(snapshot: snapshot);
  transaction.update(user.reference, <String, dynamic>{
    UserKey.name.value: '${current.name}!',
  });
});
```

これはcloud_firestoreのトランザクションなので、`createdAt`、`updatedAt`、`onCompleted` は処理されません。

## 一覧の取得

### ページング

`CollectionPaging` は、クエリのドキュメントを1ページずつ取得します。

```dart
final paging = CollectionPaging<User>(
  query: User().collectionRef.orderBy('createdAt', descending: true),
  limit: 20,
  decode: (snapshot) => User(snapshot: snapshot),
);

final users = await paging.load();

// 次のページ。続きがない場合と、完了する前にloadを呼び直した場合は空になります。
users.addAll(await paging.loadMore());
```

`load` には `fromCache` も指定できます。コレクショングループを使う場合は、`firestoreInstance.collectionGroup('user')` をクエリに指定してください。

[サンプルコード](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/example/lib/collection_paging_page.dart)

### リアルタイムに更新されるページング

`CollectionPagingListener` は、読み込んだページをリアルタイムに更新します。

```dart
final listener = CollectionPagingListener<User>(
  query: User().collectionRef.orderBy('updatedAt', descending: true),
  initialLimit: 20,
  pagingLimit: 20,
  decode: (snapshot) => User(snapshot: snapshot),
);

// 読み込み済みのすべてのドキュメント
listener.data.listen(
  (users) => print(users.length),
  onError: (Object error) => print(error),
);

// ドキュメントの変更
listener.docChanges.listen((changes) {
  for (final change in changes) {
    print('${change.doc.id} ${change.docChange.type}');
  }
});

listener.fetch();
listener.loadMore();

// 不要になったら破棄します。
await listener.dispose();
```

- `data` は[rxdart](https://pub.dev/packages/rxdart)の `ValueStream` です。`StreamBuilder` では `initialData: listener.data.value` を指定できます。
- `permission-denied` などのFirestoreのエラーと、`decode` のエラーは `data` に流れます。
- ページの読み込み中と、`hasMore` がfalseの場合は、`loadMore` は無視されます。
- `loadMore` の後は、読み込み済みのドキュメントも `added` としてもう一度 `docChanges` に通知されます。

[サンプルコード](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/example/lib/collection_paging_listener_page.dart)

### cloud_firestoreのクエリ

cloud_firestoreのクラスをそのまま使えます。

```dart
final snapshot = await User().collectionRef.limit(20).get();
final users = snapshot.docs.map((doc) => User(snapshot: doc)).toList();
```

## リアルタイム更新

```dart
final subscription = user.reference.snapshots().listen((snapshot) {
  if (snapshot.exists) {
    print(User(snapshot: snapshot).name);
  }
});

await subscription.cancel();
```

## ネストしたモデル

`Model` を継承したクラスは、ドキュメントの中にマップとして保存されます。コンストラクタは `values` を受け取る必要があります。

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

ドキュメントは次のようになります。

```json
{
  "address": { "postCode": "0000", "country": "japan" },
  "histories": [{ "country": "usa" }],
  "createdAt": "2026-01-01T00:00:00Z",
  "updatedAt": "2026-01-01T00:00:00Z"
}
```

## サブコレクション

親のコンストラクタで `Collection` を作成します。キーがコレクション名になります。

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

`Count` は `collectionRef` を受け取る通常のドキュメントです。保存するには、サブコレクションの参照を指定します。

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

ドキュメントを削除しても、サブコレクションは削除されません。

## ファイル

`Storage` はファイルをCloud Storageへアップロードします。`StorageFile` は、パスやURLなどの情報を持ちます。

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

`saveWithDoc` は、ファイルをアップロードし、その情報をドキュメントのフィールドに保存します。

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

// ファイルとフィールドを削除します。
await storage.deleteWithDoc(post.reference, PostKey.file.value, storageFile);
```

他のフィールドと一緒に保存するには、アップロードだけを行う `save` を使います。

```dart
post.file = await storage.save(
  '${post.documentPath}/${PostKey.file.value}',
  File('image.png'),
  mimeType: mimeTypePng,
  metadata: {'key': 'value'}, // Cloud Storageに保存されます。
  additionalData: <String, dynamic>{'width': 100}, // Firestoreに保存されます。
);
await documentAccessor.save(post);

await storage.delete(post.file!);
await documentAccessor.update(post);
```

Webでは `dart:io` の `File` が動作しないため、`saveBlob` と `saveBlobWithDoc` を使ってください。

アップロードの進捗を受け取るには、アップロードの前に `fetch` を呼びます。

```dart
storage.fetch();
storage.uploader.listen((snapshot) {
  print('${snapshot.bytesTransferred} / ${snapshot.totalBytes}');
});

// 不要になったら破棄します。
storage.dispose();
```

## Increment

`Increment` はサーバー側で値を加算します。複数のクライアントが同時に更新しても、正しい値になります。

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
print(card.point.promisedValue); // 9（更新後の値）
await documentAccessor.update(card);
print(card.point.value); // 9

// 0に戻します。
card.point.isClearValue = true;
await documentAccessor.update(card);
```

このフィールドだけを変更するには、`DocumentAccessor` の `increment` を使います。

```dart
await documentAccessor.increment<int>(
  card.point,
  card.reference,
  fieldName: CreditCardKey.point.value,
  value: 10,
);
```

- `incrementValue` は、ドキュメントを保存する時にバッチへ移ります。保存が完了する前にもう一度保存しても、二重に加算されません。保存に失敗した場合と、`Batch` の `discard` を呼んだ場合は元に戻ります。
- 同じモデルを複数のドキュメントに書き込む場合は、1つの `Batch` にまとめてください。ドキュメントごとに `Batch` を分けて一部だけが失敗すると、`incrementValue` は元に戻りません。
- `isClearValue` は `incrementValue` も消します。その後に `incrementValue` を設定すると、値は `incrementValue` になります。
- トランザクションでは、成功した後に `card.point.onRefresh()` を呼んでください。`value` を更新するのは `Batch` と `DocumentAccessor` だけです。
- `Model` ではなく `Document` で使ってください。`update` は `Model` のマップ全体を置き換えるため、加算する前の値が失われます。
- 0に戻す操作は、サーバーの値に関係なく0を書き込みます。そのため、他のクライアントが同時に行った加算は失われることがあります。

## 分散カウンター

1つのドキュメントを高い頻度で更新することはできません。`DistributedCounter` は、カウントを複数のドキュメント（シャード）に分けて保存します。詳しくは[Firestoreのドキュメント](https://firebase.google.com/docs/firestore/solutions/counters?hl=ja)を参照してください。

```dart
// score.dart
import 'package:flamingo/flamingo.dart';
import 'package:flamingo_annotation/flamingo_annotation.dart';

part 'score.flamingo.dart';

class Score extends Document<Score> {
  Score({super.id, super.snapshot, super.values, super.collectionRef}) {
    counter = Counter(this, ScoreKey.counter.value, 10); // シャード数は10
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

// 最初に1回だけ呼びます。シャードが既にある場合は0に戻ります。
await distributedCounter.create(score.counter);

await distributedCounter.increment(score.counter, count: 1);

final count = await distributedCounter.load(score.counter);
print(count); // 1
```

## エミュレータでのテスト

[Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite?hl=ja)と[integration_test](https://docs.flutter.dev/testing/integration-tests)を使います。`configureEmulator` は、Firestoreを使う前に呼んでください。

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

Cloud StorageのエミュレータはHTTPで通信します。Androidでは、[デバッグ用のAndroidManifest.xml](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/example/android/app/src/debug/AndroidManifest.xml)に `android:usesCleartextTraffic="true"` を設定してください。

[サンプルアプリ](https://github.com/hukusuke1007/flamingo/tree/master/flamingo/example)と[そのテスト](https://github.com/hukusuke1007/flamingo/tree/master/flamingo/example/integration_test)は、Firebaseのプロジェクトがなくてもエミュレータで動作します。

## アップグレード

3つのパッケージをまとめて更新し、コードを生成し直してください。

```sh
flutter pub upgrade --major-versions flamingo flamingo_annotation flamingo_generator
dart run build_runner build
```

4.xから5.0への主な変更点は次のとおりです。その他の変更は[CHANGELOG](https://github.com/hukusuke1007/flamingo/blob/master/flamingo/CHANGELOG.md)を参照してください。

- Webまたは `--obfuscate` でリリースする場合は、`modelName` をoverrideしてください。
- モデルの `snapshot` と `values` を削除しました。snapshotが必要な場合は、アプリ側で保持してください。モデルのフィールドに入れる場合は、`copyWith` で引き継げるように `final` を付けないでください。
- `Increment` のための `onCompleted` は不要になりました。削除してください。
- `copyWith` が生成されます。自分で書いた `copyWith` のextensionがある場合は、[モデルをコピーする](#モデルをコピーする)を参照してください。
