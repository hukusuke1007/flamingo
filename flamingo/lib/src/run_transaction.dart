import '../flamingo.dart';

/// Runs a transaction of Firestore.
// ignore: avoid_classes_with_only_static_members
class RunTransaction {
  /// Runs [transactionHandler], and returns its result.
  ///
  /// The handler can be called again if the documents are changed by others, so
  /// it must not have side effects. This throws an error after [timeout].
  ///
  /// The database of `Flamingo` is used. For the documents of other databases,
  /// use `runTransaction` of their Firestore.
  static Future<T> scope<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    return Flamingo.instance.rootReference.firestore.runTransaction<T>(
      transactionHandler,
      timeout: timeout,
    );
  }
}
