import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/field_value_generator.dart';

Builder fieldValueBuilder(BuilderOptions options) => PartBuilder(
  [const FieldValueGenerator()],
  '.flamingo.dart',
  header: '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint''',
);
