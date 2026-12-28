import 'package:firebase_core/firebase_core.dart';
import 'package:flamingo/flamingo.dart';
import 'package:flutter/foundation.dart';

/// The ports in `firebase.json`.
const firestoreEmulatorPort = 8180;
const storageEmulatorPort = 9198;

/// Initializes Flamingo and connects to the Firebase Local Emulator Suite.
///
/// The values are dummies. A project ID starting with `demo-` is only for the
/// emulator, so the actual Firebase is never accessed.
Future<void> initializeFlamingo() async {
  final platform = switch (defaultTargetPlatform) {
    _ when kIsWeb => 'web',
    TargetPlatform.iOS || TargetPlatform.macOS => 'ios',
    _ => 'android',
  };
  await Flamingo.initializeApp(
    options: FirebaseOptions(
      apiKey: 'A-dummy-api-key-for-the-local-emulator-',
      appId: '1:000000000000:$platform:0000000000000000000000',
      messagingSenderId: '000000000000',
      projectId: 'demo-flamingo',
      storageBucket: 'demo-flamingo.appspot.com',
    ),
  );
  await Flamingo.configureEmulator(
    firestorePort: firestoreEmulatorPort,
    storagePort: storageEmulatorPort,
    persistenceEnabled: true,
  );
}
