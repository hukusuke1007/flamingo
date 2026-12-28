## 5.0.0
Please use flamingo_annotation 2.0.0 and flamingo_generator 3.0.0, and run `dart run build_runner build` again.

### Breaking changes
- `Document.snapshot`, `Document.values` and `Model.values` are removed, because the raw data of Firestore remained in the memory as long as the model. The arguments of the constructors are not changed. If you need the snapshot, such as for `startAfterDocument`, keep it separately or use `CollectionPaging`.
- `Increment.value` is updated by the commit, and `incrementValue` and `isClearValue` are cleared when the document is added to `Batch` or saved by `DocumentAccessor`. It is not necessary to call `onRefresh` in `onCompleted`, so remove it.
- `Increment.isClearValue` clears `incrementValue`. `incrementValue` which is set after that is added to 0. It was ignored.
- If adding a write to `Batch` throws an error, the documents in the batch are restored and `commit` throws `StateError`. If you do not commit the batch, call `Batch.discard`. `BatchRepository` also has it.
- `DocumentAccessor.increment` updates the specified `Increment` and returns it, instead of creating another one.
- `UnsupportedError` is thrown when the collection of the model is used, if its name is unknown because the class name is changed by the release build for web or `--obfuscate`. The documents were saved in the collection such as `minified:j`. Override `modelName` to specify the name.
- `ArgumentError` is thrown if documents of different databases are added to `Batch`.
- `StateError` is thrown if Firestore is used before `Flamingo.initializeApp` or `Flamingo.overrideWithSetting`.
- The errors of Firestore and `decode` are added to `CollectionPagingListener.data`. They were not caught.
- `CollectionPagingListener.loadMore` is ignored while the previous page is loading.
- `Storage.deleteWithDoc` updates the document even if the file does not exist.
- `Type` and `kIsWasm` of cloud_firestore are not exported, because they conflict with those of dart:core and Flutter.
- The setter of `Flamingo.instance` and the constructor of `Flamingo` are removed. Use `Flamingo.overrideWithSetting`.
- `load` of `DocumentAccessor` and `CollectionPaging` throws the error of `fromCache`. `CollectionPaging` called it again with the empty list.
- `CollectionPaging.loadMore` returns the empty list if `load` is called before it is completed.
- `Storage.save` reads the file while uploading it, except on web. Do not delete or change the file before the completion.
- On web, `settings` of `Flamingo.initializeApp` has priority over `isWebCache`.

### Added
- `copyWith` is generated for each model, to copy it without changing the original. [README](https://github.com/hukusuke1007/flamingo#copy-a-model)
- `Document.copyMetadata`, `Increment.copy`, `StorageFile.copy` and `Helper.copyValue`, which are used by `copyWith`.
- `Batch.discard`, to restore the documents when the batch is not committed.
- `updatedFieldValueKey` of `DocumentAccessor.increment`.
- `Flamingo.initializeApp` and `Flamingo.overrideWithSetting` support the app other than the default one, and the app without the bucket of Cloud Storage.

### Fixed
- `Increment` was added twice if the same instance was saved again before the previous save was completed, or if it was added to `Batch` twice. The value which was set while saving was lost.
- `Increment` in `Model` was added again by every save.
- `Increment` in `Model` was cleared on the server by the save which has no other values in the `Model`, because Firestore replaces the map by the empty one. The empty map is not written in this case.
- `id`, `reference`, `documentPath` and `collectionPath` of `Document` were not consistent with each other in some cases, such as after `setSnapshot`. `Collection` and `Counter` also follow the reference of the parent.
- `createdAt` and `updatedAt` were changed even if the commit of `Batch` failed.
- `onCompleted` of the other documents was not called if one of them threw an error.
- `Batch` changed the map of the caller.
- `Batch` and `DistributedCounter` used the default database for the documents of other databases.
- `CollectionPaging` skipped documents when `loadMore` was called during `load` or after an empty page.
- `CollectionPagingListener` stopped if `decode` failed once.
- The settings were not applied to the app specified by `name` of `Flamingo.initializeApp`.
- An error of the upload was also thrown as an unhandled error, and `Storage` threw an error when it was disposed during the upload.
- The values in `Map` were not converted between int and double, and `DateTime` could not be loaded.
- `additionalData` and `metadata` of `StorageFile` were shared with the maps of the caller.

### Changed
- Web is declared as a supported platform. pub.dev could not detect it.
- The dependency on universal_io is removed. `File` of `Storage` is that of dart:io, as before.

### Performance
- The raw data is not kept in the models.
- `Storage.save` uploads the file without reading the whole of it into the memory, except on web.
- `DocumentSnapshot.data` is called only once for each document.

## 4.0.0
Supported Flutter 3.44 or later, cloud_firestore 7 and firebase_storage 14. Please use flamingo_generator 2.0.0 and run `dart run build_runner build` again.

### Breaking changes
- `save` keeps `createdAt` of the document which already has it. [#39](https://github.com/hukusuke1007/flamingo/issues/39)
- `Field` and `Count` of cloud_firestore are not exported, because `Field` conflicts with `@Field()`. Import cloud_firestore to use them.
- The default value of `storagePort` in `Flamingo.configureEmulator` is changed from 9099 to 9199.
- `DocumentAccessor.increment` returns the value after the increment instead of the added value.

### Added
- `Increment.promisedValue`. [#31](https://github.com/hukusuke1007/flamingo/issues/31)

### Fixed
- `Flamingo.configureEmulator` was ignored after `Flamingo.initializeApp`, and the app connected to the actual Firestore. It throws `StateError` if it is called after using Firestore.
- `update` cleared `createdAt` of the instance. [#39](https://github.com/hukusuke1007/flamingo/issues/39)
- `CollectionPagingListener` threw an exception when it was disposed before loading, or when `initialLimit` was null.
- `CollectionPagingListener.loadMore` cleared the list which was already returned.
- `DocumentAccessor.increment<double>` threw an exception when `value` was omitted.
- `int?` and `double?` were not converted from each other.
- `writeModel`, `writeModelList` and `writeIncrement` did not accept null.

# 3.0.0
Updated Plugins and modified example code.

## 2.18.0
Updated Plugins and modified example code.

## 2.17.0
Updated Plugins.

## 2.16.0
Updated Plugins.

## 2.15.0
Updated Plugins.

## 2.14.0
Updated Plugins.

## 2.13.0
Updated Plugins.

## 2.12.0
Updated Plugins.

## 2.11.0
Updated Plugins.

## 2.10.0
Updated Plugins.

## 2.9.0+1
CHORE: solved lint.

## 2.9.0
Supported Web.

## 2.8.0
Added defaultValue in valueFromKey. Updated example code.

## 2.7.0
Updated Plugins.

## 2.6.0
Updated Plugins.

## 2.5.1
Updated Plugins and added loadCacheOnly in DocumentAccessor.

## 2.5.0
Added loadCache and fromCache in DocumentAccessor. Added fromCache in CollectionPaging.

## 2.4.1
Bug fix => Removed onCompleted call in DocumentAccessor.

## 2.4.0
Updated Plugins.

## 2.3.0
Updated Plugins.

## 2.2.1
Bug fix.

## 2.2.0
Updated Firestore Plugins 2.0.0. Added generics types.

## 2.1.1
Upated pubspec.yaml

## 2.1.0
Updated Plugins.

## 2.0.0
Migrate this package to null safety. Sdk constraints: >=2.12.0-0 <3.0.0 based on beta release guidelines.

## 1.15.3
Refactored model.

## 1.15.2
BREAKING: Added ref, getData, getDataWithPath, deleteWithPath in Storage. Changed Storage Parameter. getDownloadUrl func and delete func. Changed StorageFile immutable.

## 1.15.1
Revert 1.15.0

## 1.15.0
BREAKING: Changed Storage Parameter. File => Uint8List.

## 1.14.1
Added getDownloadUrl and getDownloadUrlWithPath

## 1.14.0
Updated Plugins.

## 1.13.0
Added no limit feature in CollectionPaging and CollectionPagingListener.

## 1.12.0
Updated Plugins. Added getEmulatorSettings to use Firebase Emulator.

## 1.11.0
Updated Plugins.

## 1.10.0
Modified modelName and Refactored Storage.

## 1.9.0
Updated Plugins.

## 1.8.1
Modified CollectionPaging.

## 1.8.0
Modified to set Collection Reference by Snapshot.

## 1.7.0
Updated Plugins.

## 1.6.0
Modified Increment Bug.
BREAKING CHANGE: Change the implementation of Increment method.

## 1.5.1
Changed docChanges data type in CollectionPagingListener.
Updated plugins.

## 1.5.0
Added CollectionPagingListener.

## 1.4.1+2
Update README. => [WIP] Unit Test.

## 1.4.1+1
Updated CHANGELOG.

## 1.4.1
Modified initializeApp.

## 1.4.0
Upgrade Firebase Plugins.
Renamed "configure" name to "initializeApp" name.

## 1.3.0+3
Updated README.

## 1.3.0+2
Updated README about build.yaml.

## 1.3.0+1
Updated pubspec.yaml

## 1.3.0
Updated cloud firestore plugin.

## 1.2.1
Added CollectionPaging. Removed CollectionRepository and CollectionDataSource.

## 1.1.1
Added Unit Test description to README and added sample code.

## 1.1.0+1
Updated README.

## 1.1.0
Added interface classes. Added CollectionDataSource for getting collection documents.

## 1.0.0+1
Updated README.

## 1.0.0
Added feature of automatically generate code.

## 0.5.3+1
Removed base.dart export.

## 0.5.3
Updated static document path function. Added override parameter to set key of "createdAt" and "updatedAt".
Modified README.

## 0.5.2
Fixed environment.

## 0.5.1
Updated environment and README.

## 0.5.0
Added documentPath and collectionPath parameter in Document class.

## 0.4.0
Modified modelName and collectionRootReference. 

## 0.3.0
Updated flamingo root and Batch interface.

## 0.2.6
Bug fix.

## 0.2.5
Fix: Save empty data of storage in writeStorage feature.

## 0.2.4
Fix: Add empty List during updation(Thanks huma11farheen-san).

## 0.2.3
Set default values for metadata and additionalData(Thanks kikuchy-san). Updated plugin and modify document.

## 0.2.2
Remove path_provider plugin adn updated plugin.

## 0.2.1
Update plugin.

## 0.2.0+1
Deleted unnecessary files.

## 0.2.0
Update plugin and bug fix for collection reference.

## 0.1.16
Bug fix.

## 0.1.15
Bug fix.

## 0.1.14
Bug fix.

## 0.1.13
Modified property access.

## 0.1.12
Modified mapping timestamp for algolia.

## 0.1.11
Remove dependency on json_annotation #2

## 0.1.10+1
Update example's pubspec.yaml.

## 0.1.10
Update environment version.

## 0.1.9
Rename function. saveStorageAndDoc => saveWithDoc, deleteStorageAndDoc => deleteWithDoc.

## 0.1.8
Add function of raw values for document. Add function to save and delete storage and document.

## 0.1.7
Update firestore plugin.

## 0.1.6
Update environment sdk.

## 0.1.5
Update dependence plugin.

## 0.1.4
Modified batch.

## 0.1.3
Bug fix.

## 0.1.2
Add function of raw values for batch. Add Increment model. Add override method of onCompleted.

## 0.1.1+2
Modified pubspec.yaml.

## 0.1.1+1
Updated document.

## 0.1.1
Rename transaction interface.

## 0.1.0+1
Updated document.

## 0.1.0
Format source code.

## 0.0.10
Add model class of map object. Updated and README.

## 0.0.9
Updated load of DocumentAccessor and README.

## 0.0.8
Added write function. Added path parameter of storage file. Updated firebase packages. Updated README.

## 0.0.7+1
Added additionalData parameter of storage file.

## 0.0.7
Added function for mapping list and modified mapping json of storage file.

## 0.0.6
Added function for mapping map objects and added metadata to storage file.

## 0.0.5
Update initialize spec.

## 0.0.4+1
Update document.

## 0.0.4
Update plugin of firebase. 

## 0.0.3+2
Update CHANGELOG.md.  

## 0.0.3+1
Update README.md.  

## 0.0.3
Bug fix for Android.

## 0.0.2
Bug fix.

## 0.0.1
First release.