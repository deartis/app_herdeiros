// The API supplies these labels after authentication, in allocation order.
class Household {
  static List<String> _labels = ['A', 'B', 'C', 'D', 'E', 'Casa'];
  static void configure(List<String> labels) {
    if (labels.length != 6 ||
        labels.toSet().length != 6 ||
        labels.any((value) => value.trim().isEmpty)) {
      throw StateError('Cadastro de herdeiros incompleto');
    }
    _labels = List.unmodifiable(labels);
  }

  static String get payer => _labels[0];
  static String get second => _labels[1];
  static String get third => _labels[2];
  static String get fourth => _labels[3];
  static String get fifth => _labels[4];
  static String get house => _labels[5];
}
