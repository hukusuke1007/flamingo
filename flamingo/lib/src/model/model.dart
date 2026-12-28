import '../base.dart';

/// The class which is saved as a map in the document.
class Model extends Base {
  /// Creates the model from [values] if it is not null.
  Model({Map<String, dynamic>? values}) {
    if (values != null) {
      fromData(values);
    }
  }

  /// Data for save
  Map<String, dynamic> toData() => <String, dynamic>{};

  /// Data for load
  void fromData(Map<String, dynamic> data) {}
}
