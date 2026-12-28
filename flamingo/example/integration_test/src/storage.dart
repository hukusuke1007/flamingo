import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/model/post.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_io/io.dart';

import 'image_io.dart' if (dart.library.js_interop) 'image_web.dart';
import 'utils.dart';

const _metadata = {'newPost': 'true'};
const _additionalData = <String, dynamic>{
  'key0': 'key',
  'key1': 10,
  'key2': 0.123,
  'key3': true,
};

/// Uploads the image by the function for each platform.
Future<StorageFile> _save(Storage storage, Post post) async {
  final path = '${post.documentPath}/${PostKey.file.value}';
  final image = await loadImage();
  return await (kIsWeb
      ? storage.saveBlob(
          path,
          image,
          mimeType: mimeTypePng,
          metadata: _metadata,
          additionalData: _additionalData,
        )
      : storage.save(
          path,
          image as File,
          mimeType: mimeTypePng,
          metadata: _metadata,
          additionalData: _additionalData,
        ));
}

Future<StorageFile> _saveWithDoc(Storage storage, Post post) async {
  final image = await loadImage();
  return await (kIsWeb
      ? storage.saveBlobWithDoc(
          post.reference,
          PostKey.file.value,
          image,
          mimeType: mimeTypePng,
        )
      : storage.saveWithDoc(
          post.reference,
          PostKey.file.value,
          image as File,
          mimeType: mimeTypePng,
        ));
}

final Matcher _throwsObjectNotFound = throwsA(
  isA<FirebaseException>().having((e) => e.code, 'code', 'object-not-found'),
);

void main() {
  test('Should upload the file and save it into the document', () async {
    final storage = Storage()..fetch();
    final snapshots = <TaskSnapshot>[];
    storage.uploader.listen(snapshots.add);

    final post = Post();
    final file = post.file = await _save(storage, post);
    await documentAccessor.save(post);
    expect(snapshots.last.bytesTransferred, snapshots.last.totalBytes);
    storage.dispose();

    final loaded = await documentAccessor.load<Post>(Post(id: post.id));
    expect(loaded!.file, isSameFile(file));
    expect(loaded.file!.additionalData, _additionalData);
    expect(loaded.file!.metadata, _metadata);

    expect(storage.ref(file).fullPath, file.path);
    expect(await storage.getDownloadUrl(file), file.url);
    expect(await storage.getDownloadUrlWithPath(file.path), file.url);
    final metadata = await storage.ref(file).getMetadata();
    expect(metadata.contentType, mimeTypePng);
    expect(metadata.customMetadata, _metadata);

    final image = await rootBundle.load('assets/sample.jpg');
    final bytes = Uint8List.sublistView(image);
    expect(await storage.getData(file), bytes);
    expect(await storage.getDataWithPath(file.path), bytes);
  });

  test('Should delete the file', () async {
    final storage = Storage();
    final post = Post();
    final file = post.file = await _save(storage, post);
    await documentAccessor.save(post);

    await storage.delete(file);
    expect(file.isDeleted, isTrue);
    await documentAccessor.update(post);
    await expectLater(storage.getDownloadUrl(file), _throwsObjectNotFound);
    final data = await loadRaw(post);
    expect(data!.containsKey(PostKey.file.value), isTrue);
    expect(data[PostKey.file.value], isNull);
  });

  test('Should delete the file by the path', () async {
    final storage = Storage();
    final file = await _save(storage, Post());
    await storage.deleteWithPath(file.path);
    await expectLater(
      storage.getDownloadUrlWithPath(file.path),
      _throwsObjectNotFound,
    );
  });

  test('Should save and delete the file with the document', () async {
    final storage = Storage();
    final post = Post();
    final file = await _saveWithDoc(storage, post);
    final loaded = await documentAccessor.load<Post>(Post(id: post.id));
    expect(loaded!.file, isSameFile(file));

    await storage.deleteWithDoc(post.reference, PostKey.file.value, file);
    await expectLater(storage.getDownloadUrl(file), _throwsObjectNotFound);
    final data = await loadRaw(post);
    expect(data!.containsKey(PostKey.file.value), isFalse);
  });

  test('Should set null after deleting if isNotNull is false', () async {
    final storage = Storage();
    final post = Post();
    final file = await _saveWithDoc(storage, post);
    await storage.deleteWithDoc(
      post.reference,
      PostKey.file.value,
      file,
      isNotNull: false,
    );
    final data = await loadRaw(post);
    expect(data!.containsKey(PostKey.file.value), isTrue);
    expect(data[PostKey.file.value], isNull);
  });
}
