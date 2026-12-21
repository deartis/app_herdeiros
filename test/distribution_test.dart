import 'package:app_herdeiros/models/water_bill_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Preserva rateios e pagamentos com valores inteiros na API', () {
    final bill = WaterBill.fromMap({
      'id': 'test',
      'date': '2026-01-01',
      'amount': 100,
      'distributions': [
        {'name': 'A', 'value': 20, 'paid': true},
        {'name': 'B', 'value': 3.25, 'paid': false},
      ],
    });
    expect(bill.distributions.first['value'], isA<double>());
    expect(bill.distributions.last['value'], 3.25);
    expect(bill.toMap()['distributions'][0]['paid'], true);
  });
}
