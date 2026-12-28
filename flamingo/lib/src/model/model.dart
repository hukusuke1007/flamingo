import '../base.dart';

/// The class which is saved as a map in the document.
class Model extends Base {
  /// Creates the model from [values] if it is not null.
  Model({this.values}) {
    if (values != null) {
      fromData(values!);
    }
  }

  /// The data which was specified by the constructor.
  final Map<String, dynamic>? values;

  /// Data for save
  Map<String, dynamic> toData() => <String, dynamic>{};

  /// Data for load
  void fromData(Map<String, dynamic> data) {}
}
