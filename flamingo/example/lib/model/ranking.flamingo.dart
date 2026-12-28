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

extension RankingCopyWithExtension on Ranking {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// Changing the copy does not affect the original, because the lists, the
  /// maps and the models in it are also copied.
  Ranking Function({String? title}) get copyWith =>
      ({Object? title = Helper.unspecified}) =>
          Ranking(id: this.id, collectionRef: this.collectionRef)
            ..copyMetadata(this)
            ..title = identical(title, Helper.unspecified)
                ? this.title
                : title as String?;
}
