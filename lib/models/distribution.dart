// JSON can encode a whole monetary amount as an integer (e.g. 20).
List<Map<String, dynamic>> parseDistributions(dynamic input) {
  final rows = List<Map<String, dynamic>>.from(
    input ?? [],
  ).map((row) => Map.of(row)).toList();
  for (final row in rows) {
    if (row['value'] is num) {
      row['value'] = (row['value'] as num).toDouble();
    }
  }
  return rows;
}
