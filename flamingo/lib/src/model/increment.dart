import 'package:cloud_firestore/cloud_firestore.dart';

/// The number which is incremented on the server.
///
/// Call [onRefresh] in `onCompleted` of the document.
class Increment<T extends num> {
  /// Creates the field. It is usually created without arguments.
  Increment({
    this.value,
    this.incrementValue,
  });

  /// The value which was loaded from Firestore.
  final T? value;

  /// The value to be added to [value] by the next save or update.
  T? incrementValue;

  /// Set true to reset the value to 0 by the next save or update.
  bool isClearValue = false;

  /// The value which is expected after the next save or update.
  ///
  /// Unlike [onRefresh], this does not change [incrementValue] and
  /// [isClearValue], so it can be used before the commit. If other clients
  /// update the same field, the actual value is different.
  T? get promisedValue {
    if (isClearValue) {
      return _toT(0);
    }
    if (incrementValue == null) {
      return value;
    }
    return _toT((value ?? 0) + incrementValue!);
  }

  /// Returns the copy which has the same values, including the values which are
  /// not saved yet.
  Increment<T> copy() =>
      Increment<T>(value: value, incrementValue: incrementValue)
        ..isClearValue = isClearValue;

  /// Returns the data to increment the field.
  Map<String, dynamic> toData(
    num value, {
    required String fieldName,
    bool? isClear,
  }) => <String, dynamic>{
    fieldName: isClear != true ? FieldValue.increment(value) : value,
  };

  /// Returns the entity after the commit, and clears [incrementValue] and
  /// [isClearValue].
  ///
  /// Call this only in `onCompleted` of the document. If this is called before
  /// the commit, the increment is lost. Use [promisedValue] to get the value
  /// before the commit.
  Increment<T> onRefresh() {
    final result = Increment<T>(value: promisedValue);
    _clear();
    return result;
  }

  T _toT(num value) =>
      (this is Increment<double> ? value.toDouble() : value) as T;

  void _clear() {
    incrementValue = null;
    isClearValue = false;
  }
}
