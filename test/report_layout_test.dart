import 'package:app_herdeiros/helpers/report_helper.dart';
import 'package:app_herdeiros/models/maintenance_expense_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Gera relatório de manutenção e extrato com várias páginas', () async {
    final expense = MaintenanceExpense(
      description: 'Reparo do portão e da iluminação da área comum',
      amount: 600,
      date: DateTime(2026, 1, 2),
      expenseType: 'geral',
      invoiceImages: [],
      serviceImages: [],
      distributions: MaintenanceExpense.calculateDistributions(600, 'geral'),
    );
    final detail = ReportHelper.buildExpense(expense);
    final statement = ReportHelper.buildStatement(
      waterBills: [],
      expenses: List.filled(85, expense),
      iptuRecords: [],
    );
    expect((await detail.save()).length, greaterThan(1000));
    expect((await statement.save()).length, greaterThan(1000));
    expect(statement.document.pdfPageList.pages.length, greaterThan(2));
  });
}
