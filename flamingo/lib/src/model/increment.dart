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
  ///
  /// It also clears [incrementValue]. If you set [incrementValue] after this,
  /// the value becomes it.
  bool get isClearValue => _isClearValue;
  bool _isClearValue = false;
  set isClearValue(bool value) {
    _isClearValue = value;
    if (value) {
      incrementValue = null;
    }
  }

  /// The changes which are being saved, in the order of the writes.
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
        .._isClearValue = isClearValue;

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
      _setPending(_Change());
    }
    // This is usually assigned to the field of the document.
    // ignore: avoid_returning_this
    return this;
  }

  _Change<T> get _pendingChange =>
      _Change(value: incrementValue, isClear: isClearValue);

  void _setPending(_Change<T> change) {
    incrementValue = change.value;
    _isClearValue = change.isClear;
  }

  T? _apply(T? value, _Change<T> change) => change.isEmpty
      ? value
      : _toT((change.isClear ? 0 : value ?? 0) + (change.value ?? 0));

  T _toT(num value) =>
      (this is Increment<double> ? value.toDouble() : value) as T;

  _Change<T> _merge(List<_Change<T>> changes) =>
      changes.fold(_Change(), (merged, change) {
        final value = change.value;
        if (change.isClear) {
          return _Change(value: value, isClear: true);
        }
        return value == null
            ? merged
            : _Change(
                value: _toT((merged.value ?? 0) + value),
                isClear: merged.isClear,
              );
      });

  /// The changes which are being saved to other documents, but not to
  /// [document].
  List<_Change<T>> _changesFor(Object document) => [
    for (final change in _savingChanges)
      if (change.isRestorable && !change.documents.contains(document)) change,
  ];

  /// Returns the value to be written to [document], which is null if the
  /// document is not saved by [SavingIncrements.record].
  Object? _fieldValue(Object? document) {
    final change = _merge([
      if (document != null) ..._changesFor(document),
      _pendingChange,
    ]);
    final value = change.value;
    if (change.isClear) {
      return value ?? _toT(0);
    }
    return value != null ? FieldValue.increment(value) : null;
  }

  /// Moves the values to be saved to the returned changes.
  List<_Change<T>> _startSaving(Object document) {
    final pending = _pendingChange;
    final changes = _changesFor(document);
    if (!pending.isEmpty) {
      _setPending(_Change());
      _savingChanges.add(pending);
      changes.add(pending);
    }
    for (final change in changes) {
      change
        ..documents.add(document)
        ..writeCount += 1;
    }
    return changes;
  }

  _Change<T> _startSavingValue(num value, {required bool isClear}) {
    final change = _Change<T>(
      value: isClear ? null : _toT(value),
      isClear: isClear,
      isRestorable: false,
    )..writeCount = 1;
    _savingChanges.add(change);
    return change;
  }

  void _commit(_Change<T> change) {
    // It is already applied if it was written to two or more documents.
    if (_savingChanges.remove(change)) {
      _value = _apply(_value, change);
    }
  }

  void _rollback(_Change<T> change) {
    change.writeCount--;
    final index = _savingChanges.indexOf(change);
    if (change.writeCount > 0 || index == -1) {
      return;
    }
    final laterChanges = _savingChanges.sublist(index + 1);
    _savingChanges.removeAt(index);
    if (change.isMerged) {
      if (!change.isRestorable && isClearValue) {
        incrementValue = _toT((incrementValue ?? 0) - change.value!);
      }
    } else if (change.isRestorable &&
        // Otherwise the value is reset after this change in any case.
        !isClearValue &&
        !laterChanges.any((later) => later.isClear)) {
      if (change.isClear) {
        // The value has to be reset before them, but they are already written.
        // The next save writes the value after them.
        for (final later in laterChanges) {
          later.isMerged = true;
        }
      }
      _setPending(
        _merge([change, if (change.isClear) ...laterChanges, _pendingChange]),
      );
    }
  }
}

/// Resets the value to 0 if [isClear] is true, and adds [value].
class _Change<T extends num> {
  _Change({this.value, this.isClear = false, this.isRestorable = true});

  final T? value;
  final bool isClear;

  /// Whether this is saved again by the document if the commit fails.
  final bool isRestorable;

  /// The documents to which this was written.
  final Set<Object> documents = {};

  /// The number of the writes which are neither completed nor failed.
  int writeCount = 0;

  /// Whether this was merged into the reset which is saved after this.
  bool isMerged = false;

  bool get isEmpty => value == null && !isClear;
}

/// The increments which are saved by one write, to update them according to the
/// result of the commit.
///
/// This is internal, and not exported.
class SavingIncrements {
  SavingIncrements._(this._changes);

  /// Calls [toData], and calls [write] with its result.
  ///
  /// The values to be saved of the increments which [toData] wrote are moved to
  /// the returned instance after [write] succeeds.
  ///
  /// The value which is being saved is not written to the same [reference]
  /// again, but it is written to other documents.
  factory SavingIncrements.record(
    DocumentReference reference,
    Map<String, dynamic> Function() toData,
    void Function(Map<String, dynamic> data) write,
  ) {
    final firestore = reference.firestore;
    final document = (
      firestore.app.name,
      firestore.databaseId,
      reference.path,
    );
    final increments = Set<Increment>.identity();
    final previous = _recording;
    _recording = (document: document, increments: increments);
    try {
      write(toData());
    } finally {
      _recording = previous;
    }
    return SavingIncrements._({
      for (final increment in increments)
        increment: increment._startSaving(document),
    });
  }

  /// Saves [value], or 0 if [isClear] is true, regardless of
  /// [Increment.incrementValue].
  ///
  /// It is not restored, because the caller has the value.
  factory SavingIncrements.of(
    Increment increment, {
    required num value,
    required bool isClear,
  }) => SavingIncrements._({
    increment: [increment._startSavingValue(value, isClear: isClear)],
  });

  /// `toData` which is called by [SavingIncrements.record].
  static ({Object document, Set<Increment> increments})? _recording;

  final Map<Increment, List<_Change>> _changes;

  /// Returns the value to be written for [increment]. It is null if there is
  /// nothing to be written.
  static Object? fieldValue(Increment increment) {
    final recording = _recording;
    recording?.increments.add(increment);
    return increment._fieldValue(recording?.document);
  }

  /// Updates [Increment.value].
  ///
  /// [Increment.onRefresh] does nothing until [close] is called, because it is
  /// usually called in `onCompleted`.
  void commit() {
    for (final MapEntry(key: increment, value: changes) in _changes.entries) {
      changes.forEach(increment._commit);
      increment._isCommitted = true;
    }
  }

  /// Call this after `onCompleted`.
  void close() {
    for (final increment in _changes.keys) {
      increment._isCommitted = false;
    }
  }

  /// Restores the values, to be saved by the next save or update.
  void rollback() {
    for (final MapEntry(key: increment, value: changes) in _changes.entries) {
      changes.reversed.forEach(increment._rollback);
    }
  }
}
