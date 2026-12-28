import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart';

/// Returns [Blob] of the asset.
Future<Object> loadImage() async {
  final data = await rootBundle.load('assets/sample.jpg');
  return Blob([Uint8List.sublistView(data).toJS].toJS);
}
