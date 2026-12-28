// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'score.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum ScoreKey { userId, counter }

extension ScoreKeyExtension on ScoreKey {
  String get value {
    switch (this) {
      case ScoreKey.userId:
        return 'userId';
      case ScoreKey.counter:
        return 'counter';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Score doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'userId', doc.userId);

  return data;
}

/// For load data
void _$fromData(Score doc, Map<String, dynamic> data) {
  doc.userId = Helper.valueFromKey<String?>(data, 'userId', defaultValue: null);
}

extension ScoreCopyWithExtension on Score {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Score Function({String? userId}) get copyWith =>
      ({Object? userId = Helper.unspecified}) => Score(id: this.id)
        ..copyMetadata(this)
        ..userId = identical(userId, Helper.unspecified)
            ? this.userId
            : userId as String?
        ..counter.setCount(this.counter.count)
        ..numShards = this.numShards;
}
