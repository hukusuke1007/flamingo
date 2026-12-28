# flamingo_example

Demonstrates how to use flamingo. This uses [Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite), so a Firebase project is not required.

## Run the app

```sh
cd flamingo/example
firebase emulators:start
```

```sh
flutter run
```

To use an actual Firebase project, execute `flutterfire configure` and change `initializeFlamingo()` in `lib/emulator.dart`.

## Test

Start an Android emulator or an iOS simulator, and execute the following command. `flutter devices` shows the device ID.

```sh
cd flamingo/example
firebase emulators:exec "flutter test integration_test -d <device id>"
```

For the web, start [ChromeDriver](https://developer.chrome.com/docs/chromedriver) by `chromedriver --port=4444`, and execute the following command.

```sh
firebase emulators:exec "flutter drive --driver=test_driver/integration_test.dart --target=integration_test/flamingo_test.dart -d web-server"
```

## Generate code

```sh
dart run build_runner build
```
