import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/emulator.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'src/app.dart' as app;
import 'src/batch.dart' as batch;
import 'src/collection.dart' as collection;
import 'src/copy_with.dart' as copy_with;
import 'src/document_accessor.dart' as document_accessor;
import 'src/field.dart' as field;
import 'src/increment.dart' as increment;
import 'src/storage.dart' as storage;
import 'src/transaction.dart' as transaction;

/// The tests for the Firebase Local Emulator Suite.
///
/// See README.md to run.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeFlamingo);

  test('Should not connect to the emulator after using Firestore', () async {
    // Firestore ignores the settings after it is used.
    expect(rootReference.path, isEmpty);
    await expectLater(
      Flamingo.configureEmulator(firestorePort: 1),
      throwsStateError,
    );
    expect(
      firestoreInstance.settings.host,
      endsWith(':$firestoreEmulatorPort'),
    );
  });

  test('Should use the specified app', () async {
    final firestore = firestoreInstance;
    final storage = storageInstance;
    addTearDown(
      () => Flamingo.overrideWithSetting(
        firestoreInstance: firestore,
        storageInstance: storage,
        isWebCache: false,
      ),
    );
    await Flamingo.initializeApp(
      name: 'other',
      options: firestore.app.options,
      settings: const Settings(persistenceEnabled: false),
    );
    await Flamingo.configureEmulator(
      firestorePort: firestoreEmulatorPort,
      storagePort: storageEmulatorPort,
    );
    expect(firestoreInstance.app.name, 'other');
    expect(firestoreInstance.settings.persistenceEnabled, isFalse);
    expect(storageInstance.app.name, 'other');
    final user = User()..name = 'other';
    await DocumentAccessor().save(user);
    final snapshot = await firestore.doc(user.documentPath).get();
    expect(snapshot.data(), containsPair('name', 'other'));
  });

  group('DocumentAccessor', document_accessor.main);
  group('Batch', batch.main);
  group('Transaction', transaction.main);
  group('Field', field.main);
  group('copyWith', copy_with.main);
  group('Increment', increment.main);
  group('Collection', collection.main);
  group('Storage', storage.main);
  group('App', app.main);
}
