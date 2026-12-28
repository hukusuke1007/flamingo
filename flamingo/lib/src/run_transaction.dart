import '../flamingo.dart';

/// Runs a transaction of Firestore.
// ignore: avoid_classes_with_only_static_members
class RunTransaction {
  /// Runs [transactionHandler], and returns its result.
  ///
  /// The handler can be called again if the documents are changed by others, so
  /// it must not have side effects. This throws an error after [timeout].
  static Future<T> scope<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    return Flamingo.instance.firestore.runTransaction<T>(
      transactionHandler,
      timeout: timeout,
    );
  }
}
