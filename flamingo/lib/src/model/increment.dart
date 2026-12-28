import 'dart:math';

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
    _addedAfterReset.clear();
    if (value) {
      incrementValue = null;
    }
  }

  /// The changes which were written after the reset which failed.
  ///
  /// The reset by [isClearValue] is written again after them, so it has to
  /// include them.
  final List<_Change<T>> _addedAfterReset = [];

  /// The changes which are being saved, in the order of the writes.
  ///
  /// The failed ones are also kept while it is unknown whether the value is
  /// reset after them.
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
      Increment<T>(value: value, incrementValue: _pendingChange.total)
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
      _clearPending();
    }
    // This is usually assigned to the field of the document.
    // ignore: avoid_returning_this
    return this;
  }

  _Change<T> get _pendingChange => _Change(
    value: incrementValue,
    isClear: isClearValue,
    addedAfterReset: [
      // Otherwise they are reset by `DocumentAccessor.increment`.
      if (!_savingChanges.any((change) => change.isClear)) ..._addedAfterReset,
    ],
  );

  void _clearPending() {
    incrementValue = null;
    _isClearValue = false;
    _addedAfterReset.clear();
  }

  T? _apply(T? value, _Change<T> change) => change.isEmpty
      ? value
      : _toT((change.isClear ? 0 : value ?? 0) + (change.total ?? 0));

  T _toT(num value) =>
      (this is Increment<double> ? value.toDouble() : value) as T;

  T? _sum(Iterable<T?> values) => values.nonNulls.fold(
    null,
    (total, value) => _toT((total ?? 0) + value),
  );

  /// The changes which are being saved to other documents, but not to
  /// [document].
  List<_Change<T>> _changesFor(Object document) => [
    for (final change in _savingChanges)
      if (change.isRestorable &&
          !change.isFailed &&
          !change.documents.contains(document))
        change,
  ];

  /// Returns the value to be written to [document], which is null if the
  /// document is not saved by [SavingIncrements.record].
  Object? _fieldValue(Object? document) {
    final changes = [
      if (document != null) ..._changesFor(document),
      _pendingChange,
    ];
    final resetIndex = changes.lastIndexWhere((change) => change.isClear);
    final value = _sum(
      changes.skip(max(resetIndex, 0)).map((change) => change.total),
    );
    if (resetIndex != -1) {
      return value ?? _toT(0);
    }
    return value != null ? FieldValue.increment(value) : null;
  }

  /// Moves the values to be saved to the returned changes.
  List<_Change<T>> _startSaving(Object document) {
    final pending = _pendingChange;
    final changes = _changesFor(document);
    if (!pending.isEmpty) {
      for (final change in pending.addedAfterReset) {
        change.isIncluded = true;
      }
      _clearPending();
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
    final index = _savingChanges.indexOf(change);
    if (index == -1) {
      // It is already applied, because it was written to two or more documents.
      return;
    }
    for (final failed
        in _savingChanges.take(index).where((c) => c.isFailed).toList()) {
      if (change.isClear) {
        _savingChanges.remove(failed);
      } else if (failed.isClear) {
        failed.addedAfterReset.add(change);
      }
    }
    if (change.isClear) {
      _addedAfterReset.clear();
    }
    _savingChanges.remove(change);
    _value = _apply(_value, change);
  }

  void _rollback(_Change<T> change) {
    change.writeCount--;
    if (change.writeCount > 0 || !_savingChanges.contains(change)) {
      return;
    }
    change.isFailed = true;
    for (final failed
        in _savingChanges.where((c) => c.isFailed).toList().reversed) {
      final index = _savingChanges.indexOf(failed);
      final laterChanges = _savingChanges.sublist(index + 1);
      final laterResets = laterChanges.where((later) => later.isClear);
      // The reset which is saved again if it fails resets the value in any case.
      final isReset =
          isClearValue || laterResets.any((later) => later.isRestorable);
      if (failed.isRestorable && !isReset && laterResets.isNotEmpty) {
        continue;
      }
      _savingChanges.removeAt(index);
      _restore(failed, laterChanges, isReset: isReset);
    }
  }

  void _restore(
    _Change<T> change,
    List<_Change<T>> laterChanges, {
    required bool isReset,
  }) {
    final isAddedAfterReset = _addedAfterReset.remove(change);
    if (!change.isRestorable || change.isIncluded) {
      return;
    }
    if (isAddedAfterReset) {
      incrementValue = _sum([change.value, incrementValue]);
      return;
    }
    if (isReset) {
      return;
    }
    final added = [
      ...change.addedAfterReset,
      if (change.isClear) ...laterChanges,
    ];
    incrementValue = _sum([
      change.value,
      for (final failed in added)
        if (failed.isFailed && failed.isRestorable) failed.value,
      incrementValue,
    ]);
    if (change.isClear) {
      _isClearValue = true;
      _addedAfterReset.addAll(added.where((added) => !added.isFailed));
      for (final added in _addedAfterReset) {
        added.isIncluded = false;
      }
    }
  }
}

/// Resets the value to 0 if [isClear] is true, and adds [total].
class _Change<T extends num> {
  _Change({
    this.value,
    this.isClear = false,
    this.isRestorable = true,
    List<_Change<T>>? addedAfterReset,
  }) : addedAfterReset = addedAfterReset ?? [],
       total =
           [
             value,
             ...?addedAfterReset?.map((change) => change.value),
           ].nonNulls.fold(
             null,
             (total, value) => total == null ? value : total + value as T,
           );

  final T? value;
  final bool isClear;

  /// Whether this is saved again by the document if the commit fails.
  final bool isRestorable;

  /// The changes which were written between the failed reset and this, which is
  /// the reset again.
  final List<_Change<T>> addedAfterReset;

  /// The sum of [value] and [addedAfterReset] when this was created.
  final T? total;

  /// The documents to which this was written.
  final Set<Object> documents = {};

  /// The number of the writes which are neither completed nor failed.
  int writeCount = 0;

  bool isFailed = false;

  /// Whether this is in [addedAfterReset] of the reset which was written.
  bool isIncluded = false;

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
