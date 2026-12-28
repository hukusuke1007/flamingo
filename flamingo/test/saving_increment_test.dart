import 'dart:async';
import 'dart:math';

import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _Card extends Document<_Card> {
  _Card({this.isRefreshed = false, String id = 'a'})
    : super(id: id, collectionPath: 'cards');

  /// Whether to call `onRefresh` like the models for 4.x.
  final bool isRefreshed;

  Increment<int> point = Increment<int>();
  _Rank rank = _Rank();
  Error? error;

  @override
  Map<String, dynamic> toData() {
    if (error case final error?) {
      throw error;
    }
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

/// The values of `FieldValue.increment`, which can't be read.
final Map<Object?, int> _increments = {
  for (var i = -100; i <= 100; i++) FieldValue.increment(i): i,
};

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

  test('Should be updated by onRefresh after the save is completed', () async {
    final card = _Card()..point.incrementValue = 10;
    await accessor.save(card);
    card.point
      ..incrementValue = 3
      ..onRefresh();
    expect(card.point.value, 13);
    expect(card.point.incrementValue, isNull);
  });

  group('Should be restored without the commit', () {
    test('if a write is rejected', () {
      final card = _Card()..point.incrementValue = 10;
      final batch = Batch()..save(card);
      card.point.incrementValue = 3;
      final other = FakeFirestore(databaseId: 'other');
      expect(
        () => batch.save(card, reference: other.doc('cards/a')),
        throwsArgumentError,
      );
      expect(card.point.incrementValue, 13);
      expect(card.point.promisedValue, 13);
    });

    test('if toData throws', () async {
      final card = _Card()..point.incrementValue = 10;
      expect(
        () => Batch()
          ..save(card)
          ..save(_Card()..error = StateError('failed')),
        throwsStateError,
      );
      expect(card.point.incrementValue, 10);
      await accessor.save(card);
      expect(card.point.value, 10);
    });

    test('by discard', () {
      final card = _Card()..point.incrementValue = 10;
      (Batch()..save(card)).discard();
      expect(card.point.incrementValue, 10);
      expect(card.point.promisedValue, 10);
    });
  });

  group('Should be written to each document', () {
    final mirror = FakeDocumentReference('mirrors/a');

    test('in a batch', () async {
      final card = _Card()..point.incrementValue = 10;
      await (Batch()
            ..save(card)
            ..save(card, reference: mirror)
            ..update(card)
            ..update(card, reference: mirror))
          .commit();
      expect(written('point'), [
        FieldValue.increment(10),
        FieldValue.increment(10),
        isNull,
        isNull,
      ]);
      expect(card.point.value, 10);
      expect(card.point.incrementValue, isNull);
    });

    test('with the value which was set after the first write', () async {
      final card = _Card()..point.incrementValue = 10;
      final batch = Batch()..save(card);
      card.point.incrementValue = 3;
      batch.save(card, reference: mirror);
      await batch.commit();
      expect(written('point'), [
        FieldValue.increment(10),
        FieldValue.increment(13),
      ]);
      expect(card.point.value, 13);
    });

    test('of the shared increment', () async {
      final card = _Card()..point.incrementValue = 10;
      final other = _Card(id: 'b')..point = card.point;
      await (Batch()
            ..save(card)
            ..save(other))
          .commit();
      expect(written('point'), everyElement(FieldValue.increment(10)));
      expect(card.point.value, 10);
    });

    test('in two batches', () async {
      for (final [isFirstFailed, isSecondFailed] in [
        [false, false],
        [true, false],
        [false, true],
        [true, true],
      ]) {
        firestore.batches.clear();
        final card = _Card()..point.incrementValue = 10;
        final other = FakeFirestore(databaseId: 'other');
        final first = Batch()..save(card);
        final second = Batch()..save(card, reference: other.doc('cards/a'));
        expect(written('point'), [FieldValue.increment(10)]);
        expect(
          (other.batches.single.writes.single.last! as Json)['point'],
          FieldValue.increment(10),
        );
        if (isFirstFailed) {
          firestore.batches.single.error = StateError('failed');
        }
        if (isSecondFailed) {
          other.batches.single.error = StateError('failed');
        }
        for (final batch in [first, second]) {
          await batch.commit().then((_) {}, onError: (_) {});
        }
        final isFailed = isFirstFailed && isSecondFailed;
        expect(card.point.value, isFailed ? isNull : 10);
        expect(card.point.incrementValue, isFailed ? 10 : isNull);
        expect(card.point.promisedValue, 10);
      }
    });
  });

  group('If the reset fails', () {
    Future<_Card> save({required bool isSecondFailed}) async {
      final card = _Card()
        ..point = Increment<int>(value: 5)
        ..point.isClearValue = true;
      final first = accessor.save(card);
      firestore.batches.last.error = StateError('failed');
      card.point.incrementValue = 3;
      final second = accessor.save(card);
      if (isSecondFailed) {
        firestore.batches.last.error = StateError('failed');
      }
      card.point.incrementValue = 1;
      await expectLater(first, throwsStateError);
      expect(card.point.promisedValue, 4);
      await second.then((_) {}, onError: (_) {});
      expect(card.point.promisedValue, 4);
      return card;
    }

    test('Should keep the values which were set after that', () async {
      final card = await save(isSecondFailed: true);
      expect(card.point.value, 5);
      await accessor.save(card);
      expect(written('point').last, 4);
      expect(card.point.value, 4);
    });

    test('Should keep the values which were saved after that', () async {
      final card = await save(isSecondFailed: false);
      // This was added to the value which was not reset.
      expect(card.point.value, 8);
      await accessor.save(card);
      expect(written('point').last, 4);
      expect(card.point.value, 4);
    });

    test(
      'Should add the values which were saved after that only once',
      () async {
        for (final isResetFailed in [false, true]) {
          final card = _Card()..point.isClearValue = true;
          final reset = Batch()..save(card);
          firestore.batches.last.error = StateError('failed');
          card.point.incrementValue = 3;
          final adding = Batch()..save(card);
          firestore.batches.last.error = StateError('failed');
          await expectLater(reset.commit(), throwsStateError);

          final secondReset = Batch()..save(card);
          expect(written('point').last, 3);
          if (isResetFailed) {
            firestore.batches.last.error = StateError('failed');
            await expectLater(secondReset.commit(), throwsStateError);
            expect(card.point.incrementValue, isNull);
            expect(card.point.promisedValue, 3);
          } else {
            await secondReset.commit();
          }
          await expectLater(adding.commit(), throwsStateError);
          expect(card.point.isClearValue, isResetFailed);
          expect(card.point.incrementValue, isResetFailed ? 3 : isNull);
          expect(card.point.value, isResetFailed ? isNull : 3);
          expect(card.point.promisedValue, 3);
        }
      },
    );
  });

  test('Should have the result of DocumentAccessor.increment after the failed '
      'reset', () async {
    for (final isFailed in [false, true]) {
      final card = _Card()
        ..point = Increment<int>(value: 5)
        ..point.isClearValue = true;
      final first = accessor.save(card);
      firestore.batches.last.error = StateError('failed');
      final second = accessor.increment(
        card.point,
        card.reference,
        fieldName: 'point',
        value: 3,
      );
      if (isFailed) {
        firestore.batches.last.error = StateError('failed');
      }
      await first.then((_) {}, onError: (_) {});
      await second.then((_) {}, onError: (_) {});
      expect(card.point.value, isFailed ? 5 : 8);
      expect(card.point.isClearValue, isTrue);
      expect(card.point.promisedValue, isFailed ? 0 : 3);
    }
  });

  group('If DocumentAccessor.increment is called while saving', () {
    Future<void> increment(_Card card, {int value = 1, bool isClear = false}) =>
        accessor.increment(
          card.point,
          card.reference,
          fieldName: 'point',
          value: value,
          isClear: isClear,
        );
    void fail() => firestore.batches.last.error = StateError('failed');
    Future<void> wait(Iterable<Future<void>> futures) => Future.wait([
      for (final future in futures) future.then((_) {}, onError: (_) {}),
    ]);

    test('Should be restored unless it was reset', () async {
      for (final isResetFailed in [false, true]) {
        final card = _Card()
          ..point = Increment<int>(value: 5)
          ..point.incrementValue = 10;
        final saving = accessor.save(card);
        fail();
        final resetting = increment(card, isClear: true);
        if (isResetFailed) {
          fail();
        }
        await wait([saving, resetting]);
        expect(card.point.value, isResetFailed ? 5 : 0);
        expect(card.point.incrementValue, isResetFailed ? 10 : isNull);
        expect(card.point.promisedValue, isResetFailed ? 15 : 0);
      }
    });

    test('Should not be restored if it is reset again', () async {
      final card = _Card()..point.isClearValue = true;
      final saving = accessor.save(card);
      fail();
      final adding = increment(card, value: 3);
      fail();
      await wait([saving]);
      card.point.isClearValue = true;
      await wait([adding]);
      expect(card.point.incrementValue, isNull);
      expect(card.point.promisedValue, 0);
    });

    test('Should keep the value which is set after the failure', () async {
      for (final isFailed in [false, true]) {
        final card = _Card()..point.isClearValue = true;
        final saving = accessor.save(card);
        fail();
        final adding = increment(card, value: 3);
        if (isFailed) {
          fail();
        }
        await wait([saving]);
        card.point.incrementValue = 5;
        await wait([adding]);
        expect(card.point.incrementValue, 5);
        expect(card.point.copy().promisedValue, isFailed ? 5 : 8);
        await accessor.save(card);
        expect(written('point').last, isFailed ? 5 : 8);
      }
    });

    test('Should be reset after the failed reset', () async {
      final card = _Card()..point.isClearValue = true;
      final saving = accessor.save(card);
      fail();
      final adding = increment(card, value: 3);
      await wait([saving, adding]);
      expect(card.point.promisedValue, 3);
      final resetting = increment(card, isClear: true);
      expect(card.point.promisedValue, 0);
      await wait([resetting]);
      expect(card.point.promisedValue, 0);
    });

    test('Should not be written while it can be reset', () async {
      final card = _Card()..point.incrementValue = 10;
      final saving = accessor.save(card);
      fail();
      final completer = Completer<void>();
      final resetting = increment(card, isClear: true);
      firestore.batches.last.completion = completer.future;
      fail();
      await wait([saving]);
      final other = _Card(id: 'b')..point = card.point;
      await accessor.save(other);
      expect(written('point').last, isNull);
      completer.complete();
      await wait([resetting]);
      expect(card.point.incrementValue, 10);
    });

    test('Should not be written to other documents', () async {
      final card = _Card();
      final adding = increment(card, value: 3);
      final saving = accessor.save(_Card(id: 'b')..point = card.point);
      await wait([adding, saving]);
      expect(written('point'), [FieldValue.increment(3), isNull]);
      expect(card.point.value, 3);
    });
  });

  test('Should not be restored if it was reset after that', () async {
    final card = _Card()..point.incrementValue = 10;
    final first = accessor.save(card);
    firestore.batches.last.error = StateError('failed');
    card.point.isClearValue = true;
    final second = accessor.save(card);
    await expectLater(first, throwsStateError);
    expect(card.point.incrementValue, isNull);
    await second;
    expect(card.point.value, 0);
    expect(card.point.promisedValue, 0);
  });

  // The value is correct in the memory and on the server regardless of the
  // order of the changes, the writes and the errors.
  test('Should have the correct value after random operations', () async {
    for (var seed = 0; seed < 1000; seed++) {
      final random = Random(seed);
      final card = _Card(isRefreshed: random.nextBool());
      firestore.batches.clear();
      var expected = 0;
      var hasValue = false;
      final commits = <Future<void>>[];
      for (var i = 0; i < 12; i++) {
        switch (random.nextInt(7)) {
          case 0 || 1:
            final value = random.nextInt(9) - 4;
            card.point.incrementValue =
                (card.point.incrementValue ?? 0) + value;
            expected += value;
            hasValue = true;
          case 2:
            card.point.isClearValue = true;
            expected = 0;
            hasValue = true;
          case 3 || 4:
            final batch = Batch();
            for (var j = 0; j <= random.nextInt(2); j++) {
              batch.save(card);
            }
            if (random.nextInt(8) == 0) {
              batch.discard();
              continue;
            }
            if (random.nextInt(3) == 0) {
              firestore.batches.last.error = StateError('failed');
            }
            commits.add(batch.commit().then((_) {}, onError: (_) {}));
          case 5:
            // The caller saves it again if it fails, so it is not expected.
            final value = random.nextInt(9) - 4;
            final isFailed = random.nextInt(3) == 0;
            final isClear = random.nextInt(3) == 0;
            final saving = accessor.increment(
              card.point,
              card.reference,
              fieldName: 'point',
              value: value,
              isClear: isClear,
            );
            if (isFailed) {
              firestore.batches.last.error = StateError('failed');
              await saving.then((_) {}, onError: (_) {});
            } else {
              commits.add(saving);
              // The values which are not saved yet are written after this.
              if (isClear) {
                expected = card.point.incrementValue ?? 0;
              } else if (!card.point.isClearValue) {
                expected += value;
              }
              hasValue = true;
            }
          case _:
            await Future<void>.value();
        }
        expect(
          card.point.promisedValue,
          hasValue ? expected : isNull,
          reason: 'seed: $seed, operation: $i',
        );
      }
      await Future.wait(commits);
      await accessor.save(card);
      var server = 0;
      for (final batch in firestore.batches) {
        if (!batch.isCommitted || batch.error != null) {
          continue;
        }
        for (final [_, data] in batch.writes) {
          final value = (data! as Json)['point'];
          server = switch (value) {
            null => server,
            int() => value,
            _ => server + _increments[value]!,
          };
        }
      }
      expect(server, expected, reason: 'seed: $seed');
      expect(card.point.value, hasValue ? expected : isNull);
    }
  });

  test('Should be updated in Model', () async {
    final card = _Card()..rank.score.incrementValue = 0.5;
    await accessor.save(card);
    await accessor.save(card);
    // The empty map would clear the value on the server.
    expect(written('rank'), [
      {'score': FieldValue.increment(0.5)},
      isNull,
    ]);
    expect((firestore.batches.last.writes.single.last! as Json).keys, [
      'createdAt',
      'updatedAt',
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

    test('Should accept the entity whose type is not known', () async {
      final increments = <Increment>[Increment<int>(), Increment<double>()];
      for (final increment in increments) {
        await accessor.increment(
          increment,
          _Card().reference,
          fieldName: 'point',
        );
        expect(increment.value, 1);
      }
      expect(increments.last.value, isA<double>());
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
