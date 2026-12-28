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
