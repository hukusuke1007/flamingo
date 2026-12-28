import 'dart:math';

import '../../flamingo.dart';
import '../model/increment.dart' show SavingIncrements;

/// The functions which are used by the generated code.
class Helper {
  const Helper._();
  static Map<String, dynamic> fromMap(Map<String, dynamic> map) =>
      Map<String, dynamic>.from(map);

  /// Returns a random string of upper case letters and digits.
  static String randomString({int? length}) {
    const randomChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    const charsLength = randomChars.length;
    final rand = Random();
    final codeUnits = List.generate(
      length ?? 10,
      (index) {
        final n = rand.nextInt(charsLength);
        return randomChars.codeUnitAt(n);
      },
    );
    return String.fromCharCodes(codeUnits);
  }

  static void write(Map<String, dynamic> data, String key, dynamic value) {
    data[key] = value;
  }

  static void writeIncrement(
    Map<String, dynamic> data,
    Increment? entity,
    String fieldName,
  ) {
    if (entity == null) {
      return;
    }
    final value = SavingIncrements.fieldValue(entity);
    if (value != null) {
      data[fieldName] = value;
    } else {
      _omittedIncrementCount++;
    }
  }

  /// The number of times that [writeIncrement] wrote nothing.
  static int _omittedIncrementCount = 0;

  static void writeModel(Map<String, dynamic> data, String key, Model? model) {
    final previousCount = _omittedIncrementCount;
    final value = model?.toData();
    // Firestore replaces the map if the empty map is merged, so the values of
    // the omitted increments would be lost.
    if (value == null ||
        value.isNotEmpty ||
        _omittedIncrementCount == previousCount) {
      data[key] = value;
    }
  }

  static void writeModelList(
    Map<String, dynamic> data,
    String key,
    List<Model>? models,
  ) {
    _writeModelList(data, key, models);
  }

  static void writeNotNull(
    Map<String, dynamic> data,
    String key,
    dynamic value,
  ) {
    if (value != null) {
      data[key] = value;
    }
  }

  static void writeModelNotNull(
    Map<String, dynamic> data,
    String key,
    Model? model,
  ) {
    if (model != null) {
      writeModel(data, key, model);
    }
  }

  static void writeModelListNotNull(
    Map<String, dynamic> data,
    String key,
    List<Model>? models,
  ) {
    if (models != null) {
      _writeModelList(data, key, models);
    }
  }

  static void _writeModelList(
    Map<String, dynamic> data,
    String key,
    List<Model>? models,
  ) {
    data[key] = models?.map((d) => d.toData()).toList();
  }

  static void writeStorage(
    Map<String, dynamic> data,
    String key,
    StorageFile? storageFile, {
    bool isSetNull = true,
  }) => _writeStorage(
    data,
    key,
    storageFile,
    isNullIgnore: false,
    isSetNull: isSetNull,
  );

  static void writeStorageNotNull(
    Map<String, dynamic> data,
    String key,
    StorageFile? storageFile, {
    bool isSetNull = false,
  }) => _writeStorage(
    data,
    key,
    storageFile,
    isNullIgnore: true,
    isSetNull: isSetNull,
  );

  static void writeStorageList(
    Map<String, dynamic> data,
    String key,
    List<StorageFile>? storageFiles, {
    bool isSetNull = true,
  }) => _writeStorageList(
    data,
    key,
    storageFiles,
    isNullIgnore: false,
    isSetNull: isSetNull,
  );

  static void writeStorageListNotNull(
    Map<String, dynamic> data,
    String key,
    List<StorageFile>? storageFiles, {
    bool isSetNull = true,
  }) => _writeStorageList(
    data,
    key,
    storageFiles,
    isNullIgnore: true,
    isSetNull: isSetNull,
  );

  static void _writeStorage(
    Map<String, dynamic> data,
    String key,
    StorageFile? storageFile, {
    required bool isNullIgnore,
    required bool isSetNull,
  }) {
    if (storageFile != null && !storageFile.isDeleted) {
      data[key] = storageFile.toJson();
    } else if (storageFile != null || !isNullIgnore) {
      data[key] = isSetNull ? null : FieldValue.delete();
    }
  }

  static void _writeStorageList(
    Map<String, dynamic> data,
    String key,
    List<StorageFile>? storageFiles, {
    required bool isNullIgnore,
    required bool isSetNull,
  }) {
    if (storageFiles != null) {
      data[key] = [
        for (final file in storageFiles)
          if (!file.isDeleted) file.toJson(),
      ];
    } else if (!isNullIgnore) {
      data[key] = isSetNull ? null : FieldValue.delete();
    }
  }

  static StorageFile? storageFile(
    Map<String, dynamic> data,
    String folderName,
  ) {
    final fileMap = valueMapFromKey<String, dynamic>(data, folderName);
    if (fileMap != null) {
      return StorageFile.fromJson(fileMap);
    } else {
      return null;
    }
  }

  static List<StorageFile>? storageFiles(
    Map<String, dynamic> data,
    String folderName,
  ) {
    final fileMapList = valueMapListFromKey<String, dynamic>(data, folderName);
    if (fileMapList != null) {
      return fileMapList.map(StorageFile.fromJson).toList();
    } else {
      return null;
    }
  }

  static U valueFromKey<U>(
    Map<String, dynamic> data,
    String key, {
    required U defaultValue,
  }) {
    final dynamic value = data[key];
    if (value == null) {
      return defaultValue;
    }
    return _converter<U>()(value);
  }

  /// Returns the function to cast to [U]. If [U] is int, double, DateTime or its
  /// nullable, the value is converted because Firestore may return the other
  /// type.
  static U Function(dynamic value) _converter<U>() {
    final type = <U>[];
    if (type is List<int?>) {
      return (dynamic value) => (value is double ? value.toInt() : value) as U;
    }
    if (type is List<double?>) {
      return (dynamic value) => (value is int ? value.toDouble() : value) as U;
    }
    if (type is List<DateTime?>) {
      return (dynamic value) =>
          (value is Timestamp ? value.toDate() : value) as U;
    }
    return (dynamic value) => value as U;
  }

  static Map<U, V> _convertMap<U, V>(Map<dynamic, dynamic> map) {
    final convert = _converter<V>();
    return {
      for (final MapEntry(:key, :value) in map.entries)
        key as U: convert(value),
    };
  }

  static Map<U, V>? valueMapFromKey<U, V>(
    Map<String, dynamic> data,
    String key,
  ) => data[key] != null ? _convertMap<U, V>(data[key] as Map) : null;

  static List<U>? valueListFromKey<U>(Map<String, dynamic> data, String key) =>
      (data[key] as List?)?.map(_converter<U>()).toList();

  static List<Map<U, V>>? valueMapListFromKey<U, V>(
    Map<String, dynamic> data,
    String key,
  ) => (data[key] as List?)
      ?.map((dynamic d) => _convertMap<U, V>(d as Map))
      .toList();

  static Increment<U> valueFromIncrement<U extends num>(
    Map<String, dynamic> data,
    String key,
  ) => Increment(value: valueFromKey<U?>(data, key, defaultValue: null));

  /// The default value of the generated `copyWith`, to distinguish the omitted
  /// argument from null.
  static const Object unspecified = _Unspecified();

  /// Returns null if [value] is null. Otherwise returns the result of [copy].
  ///
  /// This is used by the generated `copyWith`.
  static R? copyNullable<T extends Object, R extends Object>(
    T? value,
    R Function(T value) copy,
  ) => value != null ? copy(value) : null;

  /// Copies [value] and the maps and lists in it.
  ///
  /// The copy has the types which Firestore returns, `Map<String, dynamic>` and
  /// `List<dynamic>`. Other values are not copied.
  static dynamic copyValue(dynamic value) => switch (value) {
    Map<String, dynamic>() => <String, dynamic>{
      for (final MapEntry(:key, :value) in value.entries) key: copyValue(value),
    },
    Map() => <dynamic, dynamic>{
      for (final MapEntry(:key, :value) in value.entries) key: copyValue(value),
    },
    List() => <dynamic>[for (final dynamic e in value) copyValue(e)],
    Set() => value.toSet(),
    _ => value,
  };

  /// Whether [data] has [key].
  static bool isVal(Map<String, dynamic> data, String key) =>
      data.containsKey(key);

  /// Converts the map, which is the Timestamp returned by Cloud Functions, to
  /// [Timestamp]. Returns null if the value is not a map.
  static Timestamp? timestampFromMap(dynamic data, String key) {
    // ignore: avoid_dynamic_calls
    if (data != null && data[key] is Map) {
      // ignore: avoid_dynamic_calls
      final rawTimestamp = data[key] as Map;
      final second = rawTimestamp['_seconds'] as int;
      final nanoseconds = rawTimestamp['_nanoseconds'] as int;
      return Timestamp(second, nanoseconds);
    }
    return null;
  }
}

class _Unspecified {
  const _Unspecified();
}
