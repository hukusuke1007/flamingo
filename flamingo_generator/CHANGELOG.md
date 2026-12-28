## 2.1.0
Please use flamingo 4.1.0 and flamingo_annotation 2.0.0. The generated code can't be compiled with the older version of flamingo.

- Generated `copyWith` for each model, to copy it without changing the original.
- Supported nested collections such as `Map<String, List<int>>`, `Set` and `DateTime`.
- Fixed the key of `@StorageField(folderName: ...)`. `value` returned the field name, which was different from the name in Firestore.
- Fixed `LateInitializationError` of `late` fields when the value does not exist.
- Added the documentation of the library.

## 2.0.0
Supported Dart 3.12 or later, analyzer 14, build 5 and source_gen 4. Please use flamingo 4.0.0.

- Supported fields which cannot be null. The initial value is used when the value does not exist. [#34](https://github.com/hukusuke1007/flamingo/issues/34)
- Fixed warnings about the part directive in files which do not use flamingo. [#38](https://github.com/hukusuke1007/flamingo/issues/38)
- Fixed the enum without values, which could not be compiled, for the class without annotated fields.

# 1.0.0
Updated plugins.

## 0.13.0
Updated analyzer plugins.

## 0.12.0
Added defaultValue

## 0.11.0
Bug fix.

## 0.10.0
Updated plugins.

## 0.9.0
Modified enum extension key.
Migrate this package to null safety. Sdk constraints: >=2.12.0-0 <3.0.0 based on beta release guidelines.

## 0.8.0
Updated flamingo_annotation.

## 0.7.0+2
Updated analysis_options.yaml.

## 0.7.0+1
Modified example

## 0.7.0
Update Plugins and Modified type.

## 0.6.0+1
Updated CHANGELOG.md

## 0.6.0
Modified Timestamp type.

## 0.5.0
Modified Increment field.

## 0.4.1+1
Modified homepage url.

## 0.4.1
Modified pubspec.yaml

## 0.4.0+1
Modified CHANGELOG.md

## 0.4.0
Updated plugin.

## 0.3.4
Fixed plugins

## 0.3.3
Updated plugins

## 0.3.2+1
Updated pubspec.yaml

## 0.3.2
Bug fix.

## 0.3.1
Updated plugin.

## 0.3.0
Renamed field value key.

## 0.2.0
Added description.

## 0.1.0
Initial release.
