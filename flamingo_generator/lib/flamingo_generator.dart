/// Generates the code which converts and copies the classes of
/// [flamingo](https://pub.dev/packages/flamingo).
///
/// This library is used by build_runner. The classes are annotated with
/// [flamingo_annotation](https://pub.dev/packages/flamingo_annotation).
library;

import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/field_value_generator.dart';

/// Creates the builder which generates `*.flamingo.dart`.
///
/// This is called by build_runner according to `build.yaml` of this package.
/// `copyWith` is not generated if `copy_with` of [options] is false.
Builder fieldValueBuilder(BuilderOptions options) => PartBuilder(
  [
    FieldValueGenerator(
      isCopyWithGenerated: options.config['copy_with'] as bool? ?? true,
    ),
  ],
  '.flamingo.dart',
  header: '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint''',
);
