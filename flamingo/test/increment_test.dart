import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Increment', () {
    // https://github.com/hukusuke1007/flamingo/issues/31
    test('promisedValue should not clear the increment value', () {
      final count = Increment<int>(value: 1, incrementValue: 2);
      expect(count.promisedValue, 3);
      expect(count.promisedValue, 3);
      expect(count.value, 1);
      expect(count.incrementValue, 2);
    });

    test('promisedValue should be the current value without changes', () {
      expect(Increment<int>(value: 1).promisedValue, 1);
      expect(Increment<int>().promisedValue, isNull);
    });

    test('promisedValue should be the increment value if value is null', () {
      expect(Increment<int>(incrementValue: 2).promisedValue, 2);
      expect(
        Increment<double>(incrementValue: 0.5).promisedValue,
        isA<double>().having((v) => v, 'value', 0.5),
      );
    });

    test('promisedValue should be 0 if the value is cleared', () {
      final count = Increment<int>(value: 1, incrementValue: 2)
        ..isClearValue = true;
      final score = Increment<double>(value: 1)..isClearValue = true;
      expect(count.promisedValue, 0);
      expect(count.isClearValue, isTrue);
      expect(score.promisedValue, isA<double>());
      expect(score.promisedValue, 0);
    });

    test('The value which is set after the reset should be added to 0', () {
      final count = Increment<int>(value: 1)
        ..isClearValue = true
        ..incrementValue = 3;
      expect(count.promisedValue, 3);
      final data = <String, dynamic>{};
      Helper.writeIncrement(data, count, 'count');
      expect(data, {'count': 3});
      expect(count.onRefresh().value, 3);
      expect(count.isClearValue, isFalse);
    });

    test('onRefresh should return the entity after the commit', () {
      final count = Increment<int>(value: 1, incrementValue: 2);
      final refreshed = count.onRefresh();
      expect(refreshed.value, 3);
      expect(refreshed.incrementValue, isNull);
      expect(count.incrementValue, isNull);

      count.isClearValue = true;
      expect(count.onRefresh().value, 0);
      expect(count.isClearValue, isFalse);
    });

    test('copy should not be affected by the original', () {
      final increment = Increment<int>(value: 1)
        ..isClearValue = true
        ..incrementValue = 2;
      final copy = increment.copy();
      increment.onRefresh();
      expect(copy.value, 1);
      expect(copy.incrementValue, 2);
      expect(copy.isClearValue, isTrue);
    });

    test('toData should return FieldValue unless the value is cleared', () {
      final count = Increment<int>();
      expect(count.toData(1, fieldName: 'count')['count'], isA<FieldValue>());
      expect(count.toData(0, fieldName: 'count', isClear: true), {'count': 0});
    });
  });
}
