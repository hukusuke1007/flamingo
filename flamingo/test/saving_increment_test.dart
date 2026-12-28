import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _Card extends Document<_Card> {
  _Card({this.isRefreshed = false}) : super(id: 'a', collectionPath: 'cards');

  /// Whether to call `onRefresh` like the models for 4.x.
  final bool isRefreshed;

  Increment<int> point = Increment<int>();
  _Rank rank = _Rank();

  @override
  Map<String, dynamic> toData() {
    final data = <String, dynamic>{};
    writeIncrement(data, point, 'point');
    writeModel(data, 'rank', rank);
    return data;
  }

  @override
  void onCompleted(ExecuteType executeType) {
    if (isRefreshed) {
      point = point.onRefresh();
    }
  }
}

class _Rank extends Model {
  Increment<double> score = Increment<double>();

  @override
  Map<String, dynamic> toData() {
    final data = <String, dynamic>{};
    writeIncrement(data, score, 'score');
    return data;
  }
}

void main() {
  late FakeFirestore firestore;
  setUp(() => firestore = setUpFakes());

  /// The values of the field which were written in order.
  List<Object?> written(String key) => [
    for (final batch in firestore.batches)
      for (final [_, data] in batch.writes) (data! as Json)[key],
  ];

  final accessor = DocumentAccessor();

  for (final isRefreshed in [false, true]) {
    group(isRefreshed ? 'With onRefresh' : 'Without onRefresh', () {
      test('Should be added only once before the commit completes', () async {
        final card = _Card(isRefreshed: isRefreshed)..point.incrementValue = 10;
        final first = accessor.save(card);
        expect(card.point.incrementValue, isNull);
        expect(card.point.value, isNull);
        expect(card.point.promisedValue, 10);
        final second = accessor.update(card);
        await Future.wait([first, second]);
        expect(written('point'), [FieldValue.increment(10), isNull]);
        expect(card.point.value, 10);
        expect(card.point.promisedValue, 10);
      });

      test('Should keep the value which is set while saving', () async {
        final card = _Card(isRefreshed: isRefreshed)..point.incrementValue = 10;
        final first = accessor.save(card);
        card.point.incrementValue = 3;
        expect(card.point.promisedValue, 13);
        await first;
        expect(card.point.value, 10);
        expect(card.point.incrementValue, 3);
        await accessor.save(card);
        expect(written('point'), [
          FieldValue.increment(10),
          FieldValue.increment(3),
        ]);
        expect(card.point.value, 13);
      });

      test('Should be added only once in a batch', () async {
        final card = _Card(isRefreshed: isRefreshed)..point.incrementValue = 10;
        await (Batch()
              ..save(card)
              ..update(card))
            .commit();
        expect(written('point'), [FieldValue.increment(10), isNull]);
        expect(card.point.value, 10);
      });

      test('Should be reset', () async {
        final card = _Card(isRefreshed: isRefreshed)
          ..point = Increment<int>(value: 5)
          ..point.isClearValue = true;
        final first = accessor.save(card);
        expect(card.point.isClearValue, isFalse);
        expect(card.point.promisedValue, 0);
        card.point.incrementValue = 2;
        await first;
        expect(card.point.value, 0);
        await accessor.save(card);
        expect(written('point'), [0, FieldValue.increment(2)]);
        expect(card.point.value, 2);
      });
    });
  }

  test('Should be restored if the commit fails', () async {
    final card = _Card()
      ..point.incrementValue = 10
      ..rank.score.isClearValue = true;
    final batch = Batch()..save(card);
    firestore.batches.last.error = StateError('failed');
    card.point.incrementValue = 3;
    await expectLater(batch.commit(), throwsStateError);
    expect(card.point.value, isNull);
    expect(card.point.incrementValue, 13);
    expect(card.point.promisedValue, 13);
    expect(card.rank.score.isClearValue, isTrue);
  });

  test('Should not be moved by toData', () {
    final card = _Card()..point.incrementValue = 10;
    expect(card.toData()['point'], FieldValue.increment(10));
    expect(card.point.incrementValue, 10);
    // After the transaction.
    card.point = card.point.onRefresh();
    expect(card.point.value, 10);
    expect(card.point.incrementValue, isNull);
  });

  test('Should not be moved if the write is rejected', () {
    final card = _Card()..point.incrementValue = 10;
    final batch = Batch()..save(card);
    card.point.incrementValue = 3;
    final other = FakeFirestore(databaseId: 'other');
    expect(
      () => batch.save(card, reference: other.doc('cards/a')),
      throwsArgumentError,
    );
    expect(card.point.incrementValue, 3);
  });

  test('Should be updated in Model', () async {
    final card = _Card()..rank.score.incrementValue = 0.5;
    await accessor.save(card);
    await accessor.save(card);
    expect(written('rank'), [
      {'score': FieldValue.increment(0.5)},
      isEmpty,
    ]);
    expect(card.rank.score.value, 0.5);
  });

  test('The copy should not have the value which is being saved', () async {
    final card = _Card()..point.incrementValue = 10;
    final saving = accessor.save(card);
    final copy = card.point.copy();
    expect(copy.incrementValue, isNull);
    await saving;
    expect(copy.value, isNull);
    expect(copy.promisedValue, isNull);
  });

  group('DocumentAccessor.increment', () {
    test('Should update the entity', () async {
      final card = _Card()..point.incrementValue = 5;
      Future<Increment<int>> increment(int value) => accessor.increment(
        card.point,
        card.reference,
        fieldName: 'point',
        value: value,
      );
      final results = await Future.wait([increment(1), increment(2)]);
      expect(results, everyElement(same(card.point)));
      expect(card.point.value, 3);
      // It is saved by the document.
      expect(card.point.incrementValue, 5);
    });

    test('Should not change the entity if it fails', () async {
      final point = Increment<int>(value: 1);
      final saving = accessor.increment(
        point,
        _Card().reference,
        fieldName: 'point',
      );
      expect(point.promisedValue, 2);
      firestore.batches.last.error = StateError('failed');
      await expectLater(saving, throwsStateError);
      expect(point.value, 1);
      expect(point.promisedValue, 1);
      expect(point.incrementValue, isNull);
    });
  });
}
