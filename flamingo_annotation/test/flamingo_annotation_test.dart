import 'package:flamingo_annotation/flamingo_annotation.dart';
import 'package:test/test.dart';

// The generated code depends on these default values.
void main() {
  test('Should not write null by default', () {
    expect(const Field().isWriteNotNull, isTrue);
    expect(const ModelField().isWriteNotNull, isTrue);
    expect(const StorageField().isWriteNotNull, isTrue);
  });

  test('StorageField should use the field name and set null by default', () {
    expect(const StorageField().folderName, isNull);
    expect(const StorageField().isSetNull, isTrue);
  });
}
