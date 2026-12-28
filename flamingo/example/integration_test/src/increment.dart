import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/app_user.dart';
import 'package:flamingo_example/model/credit_card.dart';
import 'package:flamingo_example/model/score.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils.dart';

class _Document extends Document<_Document> {
  @override
  String get modelName => 'incrementmodel';

  final _Model model = _Model();

  @override
  Map<String, dynamic> toData() {
    final data = <String, dynamic>{};
    writeModel(data, 'model', model);
    return data;
  }
}

class _Model extends Model {
  final Increment<int> count = Increment<int>();

  @override
  Map<String, dynamic> toData() {
    final data = <String, dynamic>{};
    writeIncrement(data, count, 'count');
    return data;
  }
}

Future<CreditCard> _load(CreditCard card) async =>
    (await documentAccessor.load<CreditCard>(CreditCard(id: card.id)))!;

void main() {
  test('Should increment, decrement and clear by the document', () async {
    final card = CreditCard()
      ..point.incrementValue = 10
      ..score.incrementValue = 1.25;
    await documentAccessor.save(card);
    expect(card.point.value, 10);
    expect(card.score.value, 1.25);
    var loaded = await _load(card);
    expect(loaded.point.value, 10);
    expect(loaded.score.value, 1.25);

    card
      ..point.incrementValue = -1
      ..score.incrementValue = -1;
    await documentAccessor.update(card);
    expect(card.point.value, 9);
    expect(card.score.value, 0.25);
    loaded = await _load(card);
    expect(loaded.point.value, 9);
    expect(loaded.score.value, 0.25);

    // Not changed without incrementValue
    await documentAccessor.update(card);
    loaded = await _load(card);
    expect(loaded.point.value, 9);

    card
      ..point.isClearValue = true
      ..score.isClearValue = true;
    await documentAccessor.update(card);
    expect(card.point.value, 0);
    expect(card.score.value, 0.0);
    loaded = await _load(card);
    expect(loaded.point.value, 0);
    expect(loaded.score.value, 0.0);
  });

  test('Should be added only once before the save completes', () async {
    final card = CreditCard()..point.incrementValue = 10;
    final first = documentAccessor.save(card);
    final second = documentAccessor.save(card);
    card.point.incrementValue = 3;
    await Future.wait([first, second, documentAccessor.update(card)]);
    expect(card.point.value, 13);
    expect((await _load(card)).point.value, 13);
  });

  test('Should be saved again after the save fails', () async {
    final card = CreditCard(collectionRef: deniedCollection)
      ..point.incrementValue = 10;
    await expectLater(
      documentAccessor.save(card),
      throwsA(isPermissionDenied),
    );
    expect(card.point.value, isNull);
    expect(card.point.incrementValue, 10);
  });

  test('Should not be cleared in Model by the next save', () async {
    final document = _Document();
    document.model.count.incrementValue = 10;
    await documentAccessor.save(document);
    await documentAccessor.save(document);
    expect((await loadRaw(document))!['model'], {'count': 10});
    expect(document.model.count.value, 10);

    // Firestore replaces the map by the empty one, so it must not be written.
    await documentAccessor.saveRaw(<String, dynamic>{
      'model': <String, dynamic>{},
    }, document.reference);
    expect((await loadRaw(document))!['model'], isEmpty);
  });

  test('Should be written to two documents', () async {
    final card = CreditCard()..point.incrementValue = 10;
    final mirror = CreditCard();
    await (Batch()
          ..save(card)
          ..save(card, reference: mirror.reference))
        .commit();
    expect(card.point.value, 10);
    expect((await _load(card)).point.value, 10);
    expect((await _load(mirror)).point.value, 10);
  });

  // https://github.com/hukusuke1007/flamingo/issues/31
  test('promisedValue should be the value after the commit', () async {
    final card = CreditCard()..point.incrementValue = 10;
    await documentAccessor.save(card);

    card.point.incrementValue = 5;
    final promisedValue = card.point.promisedValue;
    expect(promisedValue, 15);
    expect(card.point.value, 10);

    await documentAccessor.update(card);
    expect(card.point.value, promisedValue);
    expect((await _load(card)).point.value, promisedValue);
  });

  test('Should increment by DocumentAccessor', () async {
    final card = CreditCard();
    await documentAccessor.save(card);
    Future<void> increment({int point = 1, double score = 1, bool? isClear}) =>
        Future.wait([
          documentAccessor
              .increment<int>(
                card.point,
                card.reference,
                fieldName: CreditCardKey.point.value,
                value: point,
                isClear: isClear,
              )
              .then((value) => card.point = value),
          documentAccessor
              .increment<double>(
                card.score,
                card.reference,
                fieldName: CreditCardKey.score.value,
                value: score,
                isClear: isClear,
              )
              .then((value) => card.score = value),
        ]);
    Future<void> expectValues(int point, double score) async {
      final loaded = await _load(card);
      expect(loaded.point.value, point);
      expect(loaded.score.value, score);
      expect(card.point.value, point);
      expect(card.score.value, score);
    }

    await increment(point: 10, score: 0.5);
    await expectValues(10, 0.5);
    await increment(point: 100, score: 10.5);
    await expectValues(110, 11);
    await increment(point: -100, score: -2.5);
    await expectValues(10, 8.5);
    await increment(isClear: true);
    await expectValues(0, 0);
  });

  test('Should increment double by the default value', () async {
    final card = CreditCard();
    await documentAccessor.save(card);
    card.score = await documentAccessor.increment<double>(
      card.score,
      card.reference,
      fieldName: CreditCardKey.score.value,
    );
    expect(card.score.value, 1.0);
    expect((await _load(card)).score.value, 1.0);
  });

  test('Should query by the increment value', () async {
    final value = DateTime.now().millisecondsSinceEpoch;
    final user = AppUser()
      ..name = 'hoge'
      ..newMessagesCount.incrementValue = value;
    await documentAccessor.save(user);

    final paging = CollectionPaging<AppUser>(
      query: user.collectionRef.where(
        AppUserKey.newMessagesCount.value,
        isEqualTo: value,
      ),
      limit: 5,
      decode: (snap) => AppUser(snapshot: snap),
    );
    expect(await paging.load(), [isSameDocument(user)]);
  });

  test('DistributedCounter should count all shards', () async {
    final score = Score()..userId = '0001';
    await documentAccessor.save(score);
    final distributedCounter = DistributedCounter();
    await distributedCounter.create(score.counter);
    expect(await distributedCounter.load(score.counter), 0);

    for (var i = 0; i < 10; i++) {
      await distributedCounter.increment(score.counter);
    }
    await distributedCounter.increment(score.counter, count: 5);
    expect(await distributedCounter.load(score.counter), 15);
    expect(score.counter.count, 15);
    final shards = await score.counter.parentRef
        .collection(score.counter.collectionName)
        .get();
    expect(shards.docs, hasLength(score.numShards));
  });
}
