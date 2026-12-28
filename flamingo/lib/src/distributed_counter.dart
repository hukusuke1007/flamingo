import 'dart:math';

import '../flamingo.dart';

/// The interface of [DistributedCounter].
abstract class DistributedCounterRepository {
  /// Creates the shards. If they already exist, the count is reset to 0.
  Future<void> create(Counter counter);

  /// Adds [count], which is 1 by default, to one of the shards.
  Future<void> increment(Counter counter, {int count});

  /// Returns the sum of the shards, and sets it to [counter].
  Future<int> load(Counter counter);
}

/// The counter which is divided into shards, to be updated frequently.
///
/// https://firebase.google.com/docs/firestore/solutions/counters
class DistributedCounter implements DistributedCounterRepository {
  @override
  Future<void> create(Counter counter) =>
      _create(counter.parentRef, counter.collectionName, counter.numShards);

  @override
  Future<void> increment(Counter counter, {int? count}) => _increment(
    counter.parentRef,
    counter.collectionName,
    counter.numShards,
    count: count,
  );

  @override
  Future<int> load(Counter counter) async {
    final count = await _load(counter.parentRef, counter.collectionName);
    counter.setCount(count);
    return count;
  }

  Future<void> _create(
    DocumentReference ref,
    String collectionName,
    int numShards,
  ) async {
    final batch = ref.firestore.batch()
      ..set(
        ref,
        <String, dynamic>{'numShards': numShards},
        SetOptions(merge: true),
      );
    for (var i = 0; i < numShards; i++) {
      final shardRef = ref.collection(collectionName).doc(i.toString());
      batch.set(
        shardRef,
        <String, dynamic>{'count': 0},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
    return;
  }

  Future<void> _increment(
    DocumentReference ref,
    String collectionName,
    int numShards, {
    int? count,
  }) async {
    final shardId = Random().nextInt(numShards);
    final shardRef = ref.collection(collectionName).doc(shardId.toString());
    await shardRef.update(<String, dynamic>{
      'count': FieldValue.increment(count ?? 1),
    });
    return;
  }

  Future<int> _load(DocumentReference ref, String collectionName) async {
    final snapshot = await ref.collection(collectionName).get();
    return snapshot.docs.fold<int>(
      0,
      (total, item) => total + (item.get('count') as num).toInt(),
    );
  }
}
