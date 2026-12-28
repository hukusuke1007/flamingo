import 'dart:io';

import 'package:flutter/services.dart';

/// Returns [File] of the asset.
Future<Object> loadImage() async {
  final data = await rootBundle.load('assets/sample.jpg');
  final directory = await Directory.systemTemp.createTemp('flamingo');
  final file = File('${directory.path}/sample.jpg');
  await file.writeAsBytes(Uint8List.sublistView(data));
  return file;
}
