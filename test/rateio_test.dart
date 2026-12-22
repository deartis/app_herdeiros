import 'package:app_herdeiros/models/household.dart';
import 'package:app_herdeiros/models/iptu_model.dart';
import 'package:app_herdeiros/models/maintenance_expense_model.dart';
import 'package:app_herdeiros/models/water_bill_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void check(
    List<Map<String, dynamic>> rows,
    List<double> expected,
    double owed,
  ) {
    expect(rows.map((row) => row['value']), expected);
    expect(rows.where((row) => row['paid']).map((row) => row['name']), [
      Household.payer,
    ]);
    final others = rows.skip(1).take(4).where((row) => !row['paid']);
    expect(
      others.fold<double>(0, (sum, row) => sum + row['value']),
      closeTo(owed, 1e-8),
    );
  }

  test('Água sem inquilino divide a casa de baixo entre cinco', () {
    check(WaterBill.calculateDistributions(1500, isTenantPaying: false), [
      870,
      270,
      120,
      120,
      120,
    ], 630);
  });
  test('Inquilino paga a casa de baixo uma única vez', () {
    final rows = WaterBill.calculateDistributions(1500);
    expect(rows.last, {'name': WaterBill.tenant, 'paid': true, 'value': 300.0});
    check(rows.take(5).toList(), [810, 210, 60, 60, 60], 390);
  });
  test('Arredondamento fecha a conta, inclusive com centavos residuais', () {
    for (final tenant in [true, false]) {
      for (var cents = 1; cents <= 10000; cents++) {
        final rows = WaterBill.calculateDistributions(
          cents / 100,
          isTenantPaying: tenant,
        );
        var sum = 0;
        for (final row in rows) {
          final value = row['value'] as double;
          final amount = (value * 100).round();
          if (amount < 0 || amount / 100 != value) {
            fail('Cota inválida: $value');
          }
          sum += amount;
        }
        if (sum != cents) fail('Soma incorreta para $cents');
      }
    }
  });
  test('Reembolso parcial e mudança na locação preservam quitações', () {
    final first = WaterBill.calculateDistributions(1500);
    first[1]['paid'] = true;
    final second = WaterBill.calculateDistributions(
      1500,
      isTenantPaying: false,
      previous: first,
    );
    expect(second[1]['paid'], true);
    final summary = WaterSummary([
      WaterBill(amount: 1500, date: DateTime(2025), distributions: first),
      WaterBill(
        amount: 1500,
        date: DateTime(2026),
        distributions: second,
        isTenantPaying: false,
      ),
    ]);
    expect(summary.gross, 3000);
    expect(summary.own, 1680);
    expect(summary.received, 480);
    expect(summary.tenant, 300);
    expect(summary.due, 540);
    expect(summary.distribution.first['value'], 0);
  });
  test('IPTU da frente e dos fundos', () {
    check(IPTURecord.calculateDistributions(300, 'frente'), [
      60,
      60,
      60,
      60,
      60,
    ], 240);
    check(IPTURecord.calculateDistributions(300, 'fundos'), [150, 150], 150);
  });
  test('Manutenção geral e dos fundos', () {
    check(MaintenanceExpense.calculateDistributions(300, 'geral'), [
      75,
      75,
      50,
      50,
      50,
    ], 225);
    check(MaintenanceExpense.calculateDistributions(300, 'fundos'), [
      150,
      150,
    ], 150);
  });
  test('Somatório antes de arredondar preserva a despesa', () {
    for (var cents = 1; cents <= 10000; cents++) {
      final amount = cents / 100;
      for (final rows in [
        WaterBill.calculateDistributions(amount),
        IPTURecord.calculateDistributions(amount, 'frente'),
        IPTURecord.calculateDistributions(amount, 'fundos'),
        MaintenanceExpense.calculateDistributions(amount, 'geral'),
        MaintenanceExpense.calculateDistributions(amount, 'fundos'),
      ]) {
        final sum = rows.fold<double>(0, (sum, row) => sum + row['value']);
        if ((sum - amount).abs() > 1e-8) fail('Soma incorreta para $amount');
      }
    }
  });
}
