import 'package:app_herdeiros/models/water_bill_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Normaliza o rateio antigo e preserva o reembolso', () {
    final bill = WaterBill.fromMap({
      'id': 'test',
      'date': '2026-01-01',
      'amount': 100,
      'distributions': [
        {'name': 'A', 'value': 20, 'paid': true},
        {'name': 'B', 'value': 3.25, 'paid': true},
      ],
    });
    expect(bill.distributions.first['value'], isA<double>());
    expect(bill.distributions[1]['value'], 14.0);
    expect(bill.distributions[1]['paid'], true);
    expect(bill.toMap()['distributions'][0]['paid'], true);
  });
}
