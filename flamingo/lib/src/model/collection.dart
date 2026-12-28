import 'package:cloud_firestore/cloud_firestore.dart';

import '../type/type.dart';
import 'document.dart';

/// The sub collection of a document.
class Collection<T extends Document<DocumentType>> {
  /// Creates the sub collection of the document. [name] is the collection name.
  Collection(this._parent, this.name);

  final Document<DocumentType> _parent;

  /// The collection name.
  final String name;

  /// This follows the reference of the parent, which is changed by
  /// [Document.setSnapshot].
  CollectionReference<Map<String, dynamic>> get ref =>
      _parent.reference.collection(name);

  /// The path of [ref].
  String get path => ref.path;
}
