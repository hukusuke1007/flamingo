// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'ranking.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum RankingKey { title, count }

extension RankingKeyExtension on RankingKey {
  String get value {
    switch (this) {
      case RankingKey.title:
        return 'title';
      case RankingKey.count:
        return 'count';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Ranking doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'title', doc.title);

  return data;
}

/// For load data
void _$fromData(Ranking doc, Map<String, dynamic> data) {
  doc.title = Helper.valueFromKey<String?>(data, 'title', defaultValue: null);
}
