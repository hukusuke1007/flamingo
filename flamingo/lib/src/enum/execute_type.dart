/// The operation which is notified to `Document.onCompleted`.
enum ExecuteType {
  /// Saved. The document can already exist, because `save` merges the data.
  create,

  /// Updated.
  update,

  /// Deleted.
  delete,
}
