import 'package:cloud_firestore/cloud_firestore.dart';

import '../type/type.dart';
import 'document.dart';

/// The counter of `DistributedCounter`, whose shards are in the sub collection.
class Counter {
  /// Creates the counter of the document. [collectionName] is the collection name
  /// of the shards.
  Counter(this._parent, this.collectionName, this.numShards);

  final Document<DocumentType> _parent;

  /// The number of the shards.
  final int numShards;

  /// The count which was loaded by `DistributedCounter.load`.
  int get count => _count;
  int _count = 0;

  /// This follows the reference of the parent, which is changed by
  /// [Document.setSnapshot].
  DocumentReference get parentRef => _parent.reference;

  /// The collection name of the shards.
  final String collectionName;

  /// The path of [parentRef].
  String get path => parentRef.path;

  /// Changes [count]. This is called by `DistributedCounter.load`.
  // ignore: use_setters_to_change_properties
  void setCount(int value) => _count = value;
}
