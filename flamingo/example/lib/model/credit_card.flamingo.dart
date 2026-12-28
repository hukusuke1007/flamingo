// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'credit_card.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum CreditCardKey { point, score }

extension CreditCardKeyExtension on CreditCardKey {
  String get value {
    switch (this) {
      case CreditCardKey.point:
        return 'point';
      case CreditCardKey.score:
        return 'score';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(CreditCard doc) {
  final data = <String, dynamic>{};
  Helper.writeIncrement(data, doc.point, 'point');
  Helper.writeIncrement(data, doc.score, 'score');

  return data;
}

/// For load data
void _$fromData(CreditCard doc, Map<String, dynamic> data) {
  doc.point = Helper.valueFromIncrement<int>(data, 'point');
  doc.score = Helper.valueFromIncrement<double>(data, 'score');
}

extension CreditCardCopyWithExtension on CreditCard {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  CreditCard Function({Increment<int> point, Increment<double> score})
  get copyWith =>
      ({
        Object? point = Helper.unspecified,
        Object? score = Helper.unspecified,
      }) => CreditCard(id: this.id, collectionRef: this.collectionRef)
        ..copyMetadata(this)
        ..point = identical(point, Helper.unspecified)
            ? this.point.copy()
            : point as Increment<int>
        ..score = identical(score, Helper.unspecified)
            ? this.score.copy()
            : score as Increment<double>;
}
