import 'package:app_herdeiros/models/household.dart';
import 'package:app_herdeiros/models/water_bill_model.dart';
import 'package:app_herdeiros/models/iptu_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Aplica os nomes autenticados sem alterar as cotas', () {
    final names = ['Um', 'Dois', 'Três', 'Quatro', 'Cinco', 'Casa 2'];
    Household.configure(names);
    final water = WaterBill.calculateDistributions(150);
    expect(water.take(5).map((row) => row['name']), names.take(5));
    expect(water.first['value'], 81);
    expect(water[2]['value'], 6);
    final tax = IPTURecord.calculateDistributions(500, 'frente');
    expect(tax.first['paid'], true);
    expect(tax.last['name'], 'Cinco');
    expect(() => Household.configure(['Um']), throwsStateError);
  });
}
