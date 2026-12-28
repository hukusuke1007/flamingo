// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// ignore_for_file: type=lint

part of 'item.dart';

// **************************************************************************
// FieldValueGenerator
// **************************************************************************

/// Field value key
enum ItemKey { name }

extension ItemKeyExtension on ItemKey {
  String get value {
    switch (this) {
      case ItemKey.name:
        return 'name';
    }
  }
}

/// For save data
Map<String, dynamic> _$toData(Item doc) {
  final data = <String, dynamic>{};
  Helper.writeNotNull(data, 'name', doc.name);

  return data;
}

/// For load data
void _$fromData(Item doc, Map<String, dynamic> data) {
  doc.name = Helper.valueFromKey<String?>(data, 'name', defaultValue: null);
}

extension ItemCopyWithExtension on Item {
  /// Returns the copy with the specified values. Null can be specified to clear
  /// the value.
  ///
  /// The lists, the sets, the maps and the models of the annotated fields are
  /// also copied, so changing them in the copy does not affect the original.
  Item Function({String? name}) get copyWith =>
      ({Object? name = Helper.unspecified}) =>
          Item(id: this.id, collectionRef: this.collectionRef)
            ..copyMetadata(this)
            ..name = identical(name, Helper.unspecified)
                ? this.name
                : name as String?;
}
