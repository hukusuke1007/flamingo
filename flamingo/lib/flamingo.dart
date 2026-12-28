import 'package:cloud_firestore/cloud_firestore.dart'
    show
        CollectionReference,
        DocumentReference,
        FirebaseFirestore,
        Settings,
        WebPersistentMultipleTabManager;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart' show FirebaseStorage;
import 'package:flutter/foundation.dart';
import 'package:universal_io/io.dart';

// These classes are for the pipeline of cloud_firestore. They are hidden because
// `Field` conflicts with `@Field()` of flamingo_annotation, and `Type` conflicts
// with `Type` of dart:core. `kIsWasm` conflicts with that of Flutter.
export 'package:cloud_firestore/cloud_firestore.dart'
    hide Count, Field, Type, kIsWasm;
export 'package:firebase_storage/firebase_storage.dart';

export 'src/batch.dart';
export 'src/collection_paging.dart';
export 'src/collection_paging_listener.dart';
export 'src/constants.dart';
export 'src/distributed_counter.dart';
export 'src/document_accessor.dart';
export 'src/enum/execute_type.dart';
export 'src/helper/helper.dart';
export 'src/master/master.dart';
export 'src/model/collection.dart';
export 'src/model/counter.dart';
export 'src/model/document.dart';
export 'src/model/increment.dart' show Increment;
export 'src/model/model.dart';
export 'src/model/storage_file.dart';
export 'src/run_transaction.dart';
export 'src/storage.dart';
export 'src/type/type.dart';

/// Flamingo
class Flamingo {
  Flamingo._();

  /// Flamingo instance
  ///
  /// Use [overrideWithSetting] to replace the Firebase instances.
  static final Flamingo instance = Flamingo._();

  /// Flamingo initializeApp. Required before using Firebase.
  ///
  /// If [name] is specified, Firestore and Storage of that app are used.
  static Future<void> initializeApp({
    String? name,
    FirebaseOptions? options,
    Settings? settings,
    String? rootPath,
    bool isWebCache = true,
  }) async {
    final app = await Firebase.initializeApp(name: name, options: options);
    overrideWithSetting(
      firestoreInstance: FirebaseFirestore.instanceFor(app: app),
      settings: settings,
      rootPath: rootPath,
      isWebCache: isWebCache,
    );
    instance._storageApp = app;
  }

  /// Update Firebase instance and reference and settings
  ///
  /// The omitted instances and [rootPath] are reset to the default.
  /// [settings] and [isWebCache] are applied to [firestoreInstance]. On web,
  /// [settings] has priority over [isWebCache].
  static void overrideWithSetting({
    FirebaseFirestore? firestoreInstance,
    FirebaseStorage? storageInstance,
    Settings? settings,
    String? rootPath,
    required bool isWebCache,
  }) {
    final firestore = firestoreInstance ?? FirebaseFirestore.instance;
    // The settings are merged, so the latter has priority.
    if (kIsWeb && isWebCache) {
      firestore.settings = const Settings(
        persistenceEnabled: true,
        webPersistentTabManager: WebPersistentMultipleTabManager(),
      );
    }
    if (settings != null) {
      firestore.settings = settings;
    }
    // cloud_firestore fixes the settings when the first reference is created, so
    // [rootReference] is created later to accept [configureEmulator].
    instance
      .._isFirestoreUsed =
          instance._isFirestoreUsed && identical(instance._firestore, firestore)
      .._firestore = firestore
      .._firebaseStorage = storageInstance
      .._storageApp = null
      .._rootPath = rootPath ?? '/'
      .._rootReference = null;
  }

  /// The Android emulator accesses the host machine by 10.0.2.2.
  static String get _emulatorHost =>
      !kIsWeb && Platform.isAndroid ? '10.0.2.2' : 'localhost';

  /// Connect to the Firebase Local Emulator Suite.
  ///
  /// Call this after [initializeApp] and before using Firestore. Otherwise
  /// cloud_firestore ignores the settings and connects to the actual Firebase,
  /// so this throws [StateError] if [rootReference] or a document is already
  /// used. It does not detect the references which are created by [firestore].
  static Future<void> configureEmulator({
    int firestorePort = 8080,
    int storagePort = 9199,
    bool persistenceEnabled = false,
    bool sslEnabled = false,
  }) async {
    final firestore = instance._firestore ?? FirebaseFirestore.instance;
    final settings = getEmulatorSettings(
      port: firestorePort,
      persistenceEnabled: persistenceEnabled,
      sslEnabled: sslEnabled,
    );
    if (instance._isFirestoreUsed && firestore.settings.host != settings.host) {
      throw StateError(
        'configureEmulator() must be called before using Firestore.',
      );
    }
    firestore.settings = settings;
    try {
      await configureStorageEmulator(port: storagePort);
    } on FirebaseException catch (e) {
      // The app does not use Cloud Storage.
      if (e.code != 'no-bucket') {
        rethrow;
      }
    }
  }

  /// Get emulator settings
  static Settings getEmulatorSettings({
    int port = 8080,
    bool persistenceEnabled = false,
    bool sslEnabled = false,
  }) => Settings(
    persistenceEnabled: persistenceEnabled,
    host: '$_emulatorHost:$port',
    sslEnabled: sslEnabled,
  );

  /// Setting Storage Emulator
  static Future<void> configureStorageEmulator({
    int port = 9199,
  }) => instance.firebaseStorage.useStorageEmulator(_emulatorHost, port);

  /// Clear cache
  static Future<void> clearCache() =>
      Flamingo.instance.firestore.clearPersistence();

  DocumentReference<Map<String, dynamic>> get rootReference {
    final rootReference = _rootReference ??= firestore.doc(_rootPath);
    _isFirestoreUsed = true;
    return rootReference;
  }

  FirebaseFirestore get firestore {
    final firestore = _firestore;
    if (firestore == null) {
      throw StateError(
        'Flamingo is not initialized. Call Flamingo.initializeApp() first.',
      );
    }
    return firestore;
  }

  /// It is created when it is used, because it throws an exception if the app
  /// does not have the bucket.
  FirebaseStorage get firebaseStorage => _firebaseStorage ??=
      FirebaseStorage.instanceFor(app: _storageApp ?? Firebase.app());

  String _rootPath = '/';
  DocumentReference<Map<String, dynamic>>? _rootReference;
  FirebaseFirestore? _firestore;
  bool _isFirestoreUsed = false;
  FirebaseStorage? _firebaseStorage;
  FirebaseApp? _storageApp;
}

/// Firestore Instance
FirebaseFirestore get firestoreInstance => Flamingo.instance.firestore;

/// FirebaseStorage Instance
FirebaseStorage get storageInstance => Flamingo.instance.firebaseStorage;

/// RootReference
DocumentReference<Map<String, dynamic>> get rootReference =>
    Flamingo.instance.rootReference;

/// CollectionReference
CollectionReference<Map<String, dynamic>> collectionReference(String path) =>
    Flamingo.instance.rootReference.collection(path);
