import 'package:app_herdeiros/models/household.dart';

class WaterBill {
  final String? id;
  final double amount;
  final DateTime date;
  final String? imageUrl;
  final List<Map<String, dynamic>> distributions;
  final String paidBy;
  final bool isTenantPaying;

  WaterBill({
    this.id,
    required this.amount,
    required this.date,
    this.imageUrl,
    required this.distributions,
    String? paidBy,
    this.isTenantPaying = true,
  }) : paidBy = paidBy ?? Household.payer;

  factory WaterBill.fromMap(Map<String, dynamic> data) {
    return WaterBill(
      id: data['id'],
      amount: (data['amount'] ?? 0).toDouble(),
      date: DateTime.parse(data['date']),
      imageUrl: data['image_url'],
      distributions: calculateDistributions(
        (data['amount'] as num).toDouble(),
        isTenantPaying: data['is_tenant_paying'] ?? true,
        previous: List<Map<String, dynamic>>.from(data['distributions'] ?? []),
      ),
      paidBy: data['paid_by'] ?? Household.payer,
      isTenantPaying: data['is_tenant_paying'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'amount': amount,
      'date': date.toIso8601String(),
      'image_url': imageUrl,
      'distributions': distributions,
      'paid_by': paidBy,
      'is_tenant_paying': isTenantPaying,
    };
  }

  static const tenant = 'Inquilino (casa de baixo)';
  static List<String> get siblings => [
    Household.second,
    Household.third,
    Household.fourth,
    Household.fifth,
  ];

  // Two exclusive units, one shared equally by two, and one or two
  // shared equally by five. The downstairs tenant covers one full unit.
  static List<Map<String, dynamic>> calculateDistributions(
    double totalAmount, {
    bool isTenantPaying = true,
    List<Map<String, dynamic>> previous = const [],
  }) {
    final cents = (totalAmount * 100).round();
    if (cents < 0) throw ArgumentError.value(totalAmount);
    int share(int percent) => (cents * percent + 50) ~/ 100;
    final shared = isTenantPaying ? 4 : 8;
    final sister = share(shared);
    final brother = share(10 + shared);
    final rent = isTenantPaying ? share(20) : 0;
    // The payer absorbs the rounding remainder. All sisters pay equally.
    final own = cents - brother - 3 * sister - rent;
    final settled = previous
        .where((row) => row['paid'] == true)
        .map((row) => row['name'])
        .toSet();
    Map<String, dynamic> row(String name, int value, {bool paid = false}) => {
      'name': name,
      'value': value / 100,
      'paid': paid || settled.contains(name),
    };
    return [
      row(Household.payer, own, paid: true),
      row(Household.second, brother),
      for (final name in siblings.skip(1)) row(name, sister),
      if (isTenantPaying) row(tenant, rent, paid: true),
    ];
  }
}

class WaterSummary {
  int _gross = 0, _tenant = 0, _own = 0, _received = 0;
  final _pending = {for (final name in WaterBill.siblings) name: 0};

  WaterSummary(Iterable<WaterBill> bills) {
    for (final bill in bills) {
      _gross += (bill.amount * 100).round();
      for (final row in bill.distributions) {
        final name = row['name'] as String;
        final cents = ((row['value'] as num) * 100).round();
        if (name == Household.payer) {
          _own += cents;
        } else if (name == WaterBill.tenant) {
          _tenant += cents;
        } else if (row['paid'] == true) {
          _received += cents;
        } else {
          _pending[name] = _pending[name]! + cents;
        }
      }
    }
  }

  double get gross => _gross / 100;
  double get tenant => _tenant / 100;
  double get own => _own / 100;
  double get received => _received / 100;
  double get due => _pending.values.fold<int>(0, (a, b) => a + b) / 100;
  List<Map<String, dynamic>> get distribution => [
    for (final entry in _pending.entries)
      {'name': entry.key, 'value': entry.value / 100},
  ];
}
