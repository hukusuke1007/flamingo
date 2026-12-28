import 'package:cloud_firestore/cloud_firestore.dart';

/// The number which is incremented on the server.
///
/// ```dart
/// card.point.incrementValue = 1;
/// await documentAccessor.update(card);
/// ```
class Increment<T extends num> {
  /// Creates the field. It is usually created without arguments.
  Increment({
    this._value,
    this.incrementValue,
  });

  /// The value which was loaded from Firestore, including the increments which
  /// were saved after that.
  T? get value => _value;
  T? _value;

  /// The value to be added to [value] by the next save or update.
  ///
  /// This becomes null when the document is added to `Batch` or saved by
  /// `DocumentAccessor`, so it is not added twice even if the document is saved
  /// again before the commit is completed. It is restored if the commit fails.
  T? incrementValue;

  /// Set true to reset the value to 0 by the next save or update.
  bool isClearValue = false;

  /// The changes which are being saved.
  final List<_Change<T>> _savingChanges = [];

  /// Whether [value] is already updated by the commit, for [onRefresh].
  bool _isCommitted = false;

  /// The value which is expected after the changes are saved.
  ///
  /// It includes the changes which are being saved, [incrementValue] and
  /// [isClearValue]. If other clients update the same field, the actual value is
  /// different.
  T? get promisedValue =>
      [..._savingChanges, _pendingChange].fold(value, _apply);

  /// Returns the copy which has the same values, including [incrementValue] and
  /// [isClearValue].
  ///
  /// The changes which are being saved are not copied, because only the original
  /// is updated by the commit.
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

  /// Applies [incrementValue] and [isClearValue] to [value], and clears them.
  ///
  /// Call this after you write the document without `Batch` and
  /// `DocumentAccessor`, such as in a transaction. They update [value] by
  /// themselves, so it is not necessary to call this in `onCompleted`.
  Increment<T> onRefresh() {
    if (!_isCommitted) {
      _value = _apply(_value, _pendingChange);
      _clear();
    }
    // This is usually assigned to the field of the document.
    // ignore: avoid_returning_this
    return this;
  }

  _Change<T> get _pendingChange =>
      _Change(value: incrementValue, isClear: isClearValue);

  T? _apply(T? value, _Change<T> change) {
    if (change.isClear) {
      return _toT(0);
    }
    final incrementValue = change.value;
    return incrementValue != null ? _toT((value ?? 0) + incrementValue) : value;
  }

  T _toT(num value) =>
      (this is Increment<double> ? value.toDouble() : value) as T;

  void _clear() {
    incrementValue = null;
    isClearValue = false;
  }

  _SavingIncrement<T> _startSaving() {
    final saving = _SavingIncrement(this, _pendingChange);
    _clear();
    return saving;
  }
}

class _Change<T extends num> {
  const _Change({required this.value, required this.isClear});

  final T? value;
  final bool isClear;
}

/// The change of [increment] which is being saved.
class _SavingIncrement<T extends num> {
  _SavingIncrement(this.increment, this.change) {
    increment._savingChanges.add(change);
  }

  final Increment<T> increment;
  final _Change<T> change;

  void commit() {
    discard();
    increment
      .._value = increment._apply(increment._value, change)
      .._isCommitted = true;
  }

  void rollback() {
    discard();
    if (increment.isClearValue) {
      // The value is reset by the next save in any case.
      return;
    }
    increment.isClearValue = change.isClear;
    if (change.value case final value?) {
      increment.incrementValue = increment._toT(
        value + (increment.incrementValue ?? 0),
      );
    }
  }

  void discard() => increment._savingChanges.remove(change);
}

/// The increments which are saved by one write, to update them according to the
/// result of the commit.
///
/// This is internal, and not exported.
class SavingIncrements {
  SavingIncrements._(this._increments);

  /// Calls [toData], and calls [write] with its result.
  ///
  /// The values to be saved of the increments which [toData] wrote are moved to
  /// the returned instance after [write] succeeds.
  factory SavingIncrements.record(
    Map<String, dynamic> Function() toData,
    void Function(Map<String, dynamic> data) write,
  ) {
    final written = _written = Set.identity();
    try {
      write(toData());
    } finally {
      _written = null;
    }
    return SavingIncrements._([
      for (final increment in written) increment._startSaving(),
    ]);
  }

  /// Saves [value], or 0 if [isClear] is true, regardless of
  /// [Increment.incrementValue].
  static SavingIncrements of<T extends num>(
    Increment<T> increment, {
    required num value,
    required bool isClear,
  }) => SavingIncrements._([
    _SavingIncrement<T>(
      increment,
      _Change(value: increment._toT(value), isClear: isClear),
    ),
  ]);

  /// The increments which are written by `toData` of [SavingIncrements.record].
  static Set<Increment>? _written;

  final List<_SavingIncrement> _increments;

  /// Notifies that `toData` wrote [increment].
  static void onWrite(Increment increment) => _written?.add(increment);

  /// Updates [Increment.value].
  ///
  /// [Increment.onRefresh] does nothing until [close] is called, because it is
  /// usually called in `onCompleted`.
  void commit() {
    for (final increment in _increments) {
      increment.commit();
    }
  }

  /// Call this after `onCompleted`.
  void close() {
    for (final _SavingIncrement(:increment) in _increments) {
      increment._isCommitted = false;
    }
  }

  /// Restores the values, to be saved by the next save or update.
  void rollback() {
    for (final increment in _increments) {
      increment.rollback();
    }
  }

  /// Forgets the values without restoring them.
  void discard() {
    for (final increment in _increments) {
      increment.discard();
    }
  }
}
