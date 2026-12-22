import 'dart:io';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/household.dart';
import '../models/water_bill_model.dart';
import '../models/maintenance_expense_model.dart';
import '../models/iptu_model.dart';
import 'report_layout.dart';

class ReportHelper {
  static final _money = ReportLayout.money;
  static Future<void> _share(
    pw.Document pdf,
    String filename,
    String title,
  ) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$filename.pdf');
    await file.writeAsBytes(await pdf.save());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: title),
    );
  }

  static Future<void> generateAndShareWaterBillReport(WaterBill bill) => _share(
    buildWaterBill(bill),
    'relatorio_agua_${bill.id}',
    'Resumo da conta de água',
  );
  static Future<void> generateAndShareExpenseReport(
    MaintenanceExpense expense,
  ) => _share(
    buildExpense(expense),
    'relatorio_obra_${expense.id}',
    'Resumo de manutenção',
  );
  static Future<void> generateAndShareWaterSummaryReport(
    List<WaterBill> bills,
  ) => _share(
    buildWaterSummary(bills),
    'relatorio_agua_geral',
    'Relatório de água',
  );
  static Future<void> generateGeneralStatementReport({
    required List<WaterBill> waterBills,
    required List<MaintenanceExpense> expenses,
    required List<IPTURecord> iptuRecords,
  }) => _share(
    buildStatement(
      waterBills: waterBills,
      expenses: expenses,
      iptuRecords: iptuRecords,
    ),
    'extrato_geral_heranca',
    'Extrato geral',
  );

  static pw.Document buildWaterBill(WaterBill bill) => _detail(
    'Conta de água',
    bill.date,
    bill.paidBy,
    bill.amount,
    bill.distributions,
    bill.isTenantPaying
        ? 'O inquilino pagou a cota da casa de baixo.'
        : 'Os cinco herdeiros dividem a cota da casa de baixo.',
  );
  static pw.Document buildExpense(MaintenanceExpense expense) => _detail(
    'Obras e manutenção',
    expense.date,
    expense.paidBy,
    expense.amount,
    expense.distributions,
    '${expense.expenseType == "fundos" ? "Casa dos fundos" : "Geral"} · ${expense.description}',
  );

  static pw.Document _detail(
    String title,
    DateTime date,
    String payer,
    double gross,
    List<Map<String, dynamic>> rows,
    String detail,
  ) {
    final l = ReportLayout();
    final pending = rows
        .where((d) => d['paid'] != true)
        .fold<double>(0, (sum, d) => sum + (d['value'] as num));
    l.pages([
      l.title(title, ReportLayout.date(date)),
      l.highlight('Valor da conta', gross, 'Pagamento integral por $payer'),
      l.note(detail),
      l.section('Rateio por responsável'),
      l.table(
        ['Responsável', 'Cota', 'Situação'],
        [
          for (final d in rows)
            [
              d['name'] as String,
              _money(d['value']),
              d['name'] == payer
                  ? 'Cota própria'
                  : d['paid'] == true
                  ? 'Pago'
                  : 'Pendente',
            ],
        ],
        widths: [2, 1.2, 1.3],
        status: true,
      ),
      l.section('Acerto de contas'),
      l.table(
        ['Descrição', 'Valor'],
        [
          ['Cotas quitadas, incluindo a do pagador', _money(gross - pending)],
        ],
        total: ['Saldo a receber', _money(pending)],
        widths: [2.4, 1],
      ),
    ]);
    return l.doc;
  }

  static pw.Document buildWaterSummary(List<WaterBill> bills) {
    final l = ReportLayout();
    final s = WaterSummary(bills);
    final payer = Household.payer;
    final rented = bills.where((b) => b.isTenantPaying).length;
    final paid = _balances(bills.map((b) => b.distributions));
    l.pages([
      l.title(
        'Contas de água',
        '${ReportLayout.period(bills.map((b) => b.date))}   /   ${bills.length} ${bills.length == 1 ? "conta" : "contas"}',
      ),
      l.highlight(
        'Quanto $payer tem a receber',
        s.due,
        'Casa de baixo   /   Contas pagas pelo inquilino: $rented de ${bills.length}',
      ),
      l.section('Como o saldo foi calculado'),
      l.table(
        ['Movimentação', 'Valor'],
        [
          ['Total pago por $payer', _money(s.gross)],
          ['Cota de $payer', '- ${_money(s.own)}'],
          ['Recebido do inquilino', '- ${_money(s.tenant)}'],
          [
            'Reembolsos dos irmãos',
            s.received == 0 ? _money(0) : '- ${_money(s.received)}',
          ],
        ],
        total: ['Saldo dos irmãos', _money(s.due)],
        widths: [2, 1],
      ),
      l.section('Saldo por irmão'),
      _heirTable(l, paid),
      l.note(
        'Cada imóvel responde por 20% da conta. Quando o inquilino não paga, os cinco herdeiros dividem a cota da casa de baixo em partes iguais.',
      ),
    ]);
    return l.doc;
  }

  static Map<String, ({double paid, double due})> _balances(
    Iterable<List<Map<String, dynamic>>> entries,
  ) {
    final totals = {
      for (final name in WaterBill.siblings) name: (paid: 0.0, due: 0.0),
    };
    for (final rows in entries) {
      for (final d in rows) {
        final name = d['name'] as String;
        final previous = totals[name];
        if (previous == null) continue;
        final amount = (d['value'] as num).toDouble();
        totals[name] = d['paid'] == true
            ? (paid: previous.paid + amount, due: previous.due)
            : (paid: previous.paid, due: previous.due + amount);
      }
    }
    return totals;
  }

  static pw.Widget _heirTable(
    ReportLayout l,
    Map<String, ({double paid, double due})> totals,
  ) {
    final paid = totals.values.fold<double>(0, (sum, r) => sum + r.paid);
    final due = totals.values.fold<double>(0, (sum, r) => sum + r.due);
    List<String> line(String name, double paid, double due) => [
      name,
      _money(paid + due),
      _money(paid),
      _money(due),
    ];
    return l.table(
      ['Herdeiro', 'Cota total', 'Já pago', 'Pendente'],
      [
        for (final entry in totals.entries)
          line(entry.key, entry.value.paid, entry.value.due),
      ],
      total: line('Total', paid, due),
      widths: [1.2, 1, 1, 1],
    );
  }

  static pw.Document buildStatement({
    required List<WaterBill> waterBills,
    required List<MaintenanceExpense> expenses,
    required List<IPTURecord> iptuRecords,
  }) {
    final l = ReportLayout();
    final entries = [
      for (final b in waterBills)
        (
          date: b.date,
          category: 'Água',
          label: 'Conta de água',
          amount: b.amount,
          rows: b.distributions,
        ),
      for (final e in expenses)
        (
          date: e.date,
          category: 'Manutenção',
          label: e.description,
          amount: e.amount,
          rows: e.distributions,
        ),
      for (final i in iptuRecords)
        (
          date: i.date,
          category: 'IPTU',
          label: i.description,
          amount: i.amount,
          rows: i.distributions,
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));
    final stats = _balances(entries.map((e) => e.rows));
    final due = stats.values.fold<double>(0, (sum, r) => sum + r.due);
    final gross = entries.fold<double>(0, (sum, e) => sum + e.amount);
    final categories = <List<String>>[];
    for (final name in ['Água', 'Manutenção', 'IPTU']) {
      final items = entries.where((e) => e.category == name);
      final amount = items.fold<double>(0, (sum, e) => sum + e.amount);
      final pending = _balances(
        items.map((e) => e.rows),
      ).values.fold<double>(0, (sum, r) => sum + r.due);
      categories.add([
        name,
        items.length.toString(),
        _money(amount),
        _money(pending),
      ]);
    }
    l.pages([
      l.title('Extrato geral', ReportLayout.period(entries.map((e) => e.date))),
      l.highlight(
        'Quanto ${Household.payer} tem a receber',
        due,
        'Despesas de ${_money(gross)}   /   ${entries.length} lançamentos',
      ),
      l.section('Despesas por categoria'),
      l.table(
        ['Categoria', 'Registros', 'Valor integral', 'Pendente'],
        categories,
        total: ['Total', '${entries.length}', _money(gross), _money(due)],
        widths: [1.15, 0.72, 1.15, 1.1],
      ),
      l.section('Saldo por irmão'),
      _heirTable(l, stats),
      l.note(
        'O valor integral inclui todas as cotas. O saldo pendente reúne apenas as dívidas dos irmãos.',
      ),
      if (entries.isNotEmpty) ...[
        pw.NewPage(),
        l.title(
          'Histórico de despesas',
          '${entries.length} lançamentos, do mais recente ao mais antigo',
        ),
        l.table(
          ['Data', 'Categoria', 'Descrição', 'Valor integral'],
          [
            for (final e in entries)
              [
                ReportLayout.date(e.date),
                e.category,
                e.label,
                _money(e.amount),
              ],
          ],
          left: 3,
          dense: true,
          widths: [1, 1.1, 2.6, 1.25],
          total: ['Total', '', '', _money(gross)],
        ),
      ],
    ]);
    return l.doc;
  }
}
