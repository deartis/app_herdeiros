import 'package:app_herdeiros/models/household.dart';
import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/water_bill_model.dart';
import '../models/maintenance_expense_model.dart';
import '../models/iptu_model.dart';

class ReportHelper {
  static Future<void> generateAndShareWaterBillReport(WaterBill bill) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Relatório de Conta de Água',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Data: ${DateFormat('dd/MM/yyyy').format(bill.date)}'),
            pw.Text('Valor Total: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(bill.amount)}'),
            pw.Text(
              'Pagador Integral: ${bill.paidBy}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Divisão entre Herdeiros:',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Nome',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Valor',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Status',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                ...bill.distributions.map(
                  (e) => pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(e['name']),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(NumberFormat.simpleCurrency(locale: 'pt_BR').format(e['value'])),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          e['paid'] == true ? 'PAGO' : 'PENDENTE',
                          style: pw.TextStyle(
                            color: e['paid'] == true
                                ? PdfColors.green
                                : PdfColors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              'Gerado automaticamente pelo App Controle de Herança',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          ],
        ),
      ),
    );

    final bytes = await pdf.save();
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/relatorio_agua_${bill.id}.pdf');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Resumo da Conta de Água',
      ),
    );
  }

  static Future<void> generateAndShareExpenseReport(
    MaintenanceExpense expense,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Relatório de Gasto de Obra/Serviço',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Descrição: ${expense.description}'),
            pw.Text('Data: ${DateFormat('dd/MM/yyyy').format(expense.date)}'),
            pw.Text('Valor Total: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(expense.amount)}'),
            pw.Text(
              'Pagador: ${expense.paidBy}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Tipo: ${expense.expenseType == 'fundos' ? 'Casa dos Fundos' : 'Geral'}',
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Divisão de Custos:',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Nome',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Valor',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Status',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                ...expense.distributions.map(
                  (e) => pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(e['name']),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(NumberFormat.simpleCurrency(locale: 'pt_BR').format(e['value'])),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(
                          e['paid'] == true ? 'PAGO' : 'PENDENTE',
                          style: pw.TextStyle(
                            color: e['paid'] == true
                                ? PdfColors.green
                                : PdfColors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              'Gerado automaticamente pelo App Controle de Herança',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          ],
        ),
      ),
    );

    final bytes = await pdf.save();
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/relatorio_obra_${expense.id}.pdf');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Resumo do Gasto de Obra',
      ),
    );
  }

  /// Gera um relatório acumulado de todas as contas de água passadas na
  /// lista e compartilha em PDF. A divisão considera apenas os cinco herdeiros
  /// (exclui casas/comércios), usando os mesmos percentuais aplicados em cada
  /// conta individual.
  static Future<void> generateAndShareWaterSummaryReport(
    List<WaterBill> bills,
  ) async {
    final pdf = pw.Document();

    // compute totals for: B + 3 irmãs (excluindo A e casas externas)
    final Map<String, double> totals = {
      Household.second: 0.0,
      Household.third: 0.0,
      Household.fourth: 0.0,
      Household.fifth: 0.0,
    };
    for (var bill in bills) {
      final distributions = WaterBill.calculateDistributions(bill.amount);
      for (var d in distributions) {
        final name = d['name'] as String?;
        final value = d['value'] as double?;
        if (name != null && totals.containsKey(name)) {
          totals[name] = totals[name]! + (value ?? 0.0);
        }
      }
    }
    final double total = totals.values.fold(0.0, (a, b) => a + b);
    final distribution = totals.entries
        .map((e) => {'name': e.key, 'value': e.value})
        .toList();

    // Calculate total bills amount
    final double totalBillsAmount = bills.fold(
      0.0,
      (sum, bill) => sum + bill.amount,
    );

    // Calculate A's paid amount (1 cota como herdeiro + 2 casas externas = 3/5 = 60%)
    final double payerTotal = totalBillsAmount * 0.6;

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Relatório de Divisão Final - Contas de Água',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Total de contas: ${bills.length}'),
            pw.Text(
              'Total de Água: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(totalBillsAmount)}',
            ),
            pw.Text(
              'Total Pago por ${Household.payer}: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(payerTotal)}',
            ),
            pw.Text('Total a cobrar: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(total)}'),
            pw.SizedBox(height: 20),
            pw.Text(
              'Divisão Final:',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Nome',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(
                        'Valor',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                ...distribution.map((e) {
                  final name = e['name'] as String? ?? '';
                  final value = (e['value'] as double?) ?? 0.0;
                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(name),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(NumberFormat.simpleCurrency(locale: 'pt_BR').format(value)),
                      ),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              'Gerado automaticamente pelo App Controle de Herança',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          ],
        ),
      ),
    );

    final bytes = await pdf.save();
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/relatorio_agua_geral.pdf');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Relatório Geral de Contas de Água',
      ),
    );
  }

  static Future<void> generateGeneralStatementReport({
    required List<WaterBill> waterBills,
    required List<MaintenanceExpense> expenses,
    required List<IPTURecord> iptuRecords,
  }) async {
    final pdf = pw.Document();

    final heirs = [Household.second, Household.third, Household.fourth, Household.fifth];
    final Map<String, Map<String, double>> heirStats = {};

    for (var heir in heirs) {
      heirStats[heir] = {'paid': 0.0, 'pending': 0.0};
    }

    void processDistributions(List<Map<String, dynamic>> distributions) {
      for (var d in distributions) {
        final name = d['name'] as String;
        final value = (d['value'] as num).toDouble();
        final paid = d['paid'] as bool;

        if (heirStats.containsKey(name)) {
          if (paid) {
            heirStats[name]!['paid'] = heirStats[name]!['paid']! + value;
          } else {
            heirStats[name]!['pending'] = heirStats[name]!['pending']! + value;
          }
        }
      }
    }

    for (var b in waterBills) { processDistributions(b.distributions); }
    for (var e in expenses) { processDistributions(e.distributions); }
    for (var i in iptuRecords) { processDistributions(i.distributions); }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Extrato Consolidado de Herança',
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(DateFormat('dd/MM/yyyy').format(DateTime.now())),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          pw.Text('Resumo de Saldos por Herdeiro',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Herdeiro', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Total Pago', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Total Pendente', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                ],
              ),
              ...heirs.map((heir) => pw.TableRow(
                children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(heir)),
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(NumberFormat.simpleCurrency(locale: 'pt_BR').format(heirStats[heir]!['paid']!), style: const pw.TextStyle(color: PdfColors.green))),
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(NumberFormat.simpleCurrency(locale: 'pt_BR').format(heirStats[heir]!['pending']!), style: const pw.TextStyle(color: PdfColors.red))),
                ],
              )),
            ],
          ),

          pw.SizedBox(height: 30),
          pw.Text('Detalhamento Cronológico',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),

          _buildCategorySection('Contas de Água', waterBills.map((b) => {'date': b.date, 'desc': 'Conta de Água', 'val': b.amount}).toList()),
          _buildCategorySection('Obras e Serviços', expenses.map((e) => {'date': e.date, 'desc': e.description, 'val': e.amount}).toList()),
          _buildCategorySection('IPTU', iptuRecords.map((i) => {'date': i.date, 'desc': i.description, 'val': i.amount}).toList()),

          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 40),
            child: pw.Center(
              child: pw.Text('Gerado automaticamente pelo App Controle de Herança',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
            ),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/extrato_geral_heranca.pdf');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Extrato Geral de Herança',
      ),
    );
  }

  static pw.Widget _buildCategorySection(String title, List<Map<String, dynamic>> items) {
    if (items.isEmpty) return pw.SizedBox();
    items.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 8),
          child: pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.blue)),
        ),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey),
          children: [
            ...items.map((item) => pw.TableRow(
              children: [
                pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(DateFormat('dd/MM/yy').format(item['date'] as DateTime))),
                pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(item['desc'] as String)),
                pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(NumberFormat.simpleCurrency(locale: 'pt_BR').format(item['val']))),
              ],
            )),
          ],
        ),
        pw.SizedBox(height: 10),
      ],
    );
  }
}
