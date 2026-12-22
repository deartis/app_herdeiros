import 'package:app_herdeiros/helpers/report_helper.dart';
import 'package:app_herdeiros/models/water_bill_model.dart';
import 'dart:convert';
import 'dart:io';
import 'package:app_herdeiros/features/reports/water_report_screen.dart';
import 'package:app_herdeiros/features/reports/general_report_screen.dart';
import 'package:app_herdeiros/features/water_bill/water_bill_history_screen.dart';
import 'package:app_herdeiros/models/household.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';

void main() {
  final dir = Platform.environment['AUDIT_DIR'];
  // The default fixture combines both rental scenarios and one reimbursement.
  List<int> fixture(String name) {
    if (dir != null) return File('$dir/$name.json').readAsBytesSync();
    if (name == 'session') {
      return utf8.encode(
        jsonEncode({
          'labels': ['A', 'B', 'C', 'D', 'E', 'Casa'],
        }),
      );
    }
    if (name != 'water_bills') return utf8.encode('[]');
    return utf8.encode(
      jsonEncode([
        for (final rented in [true, false])
          {
            'date': rented ? '2026-01-01' : '2026-02-01',
            'amount': 1500,
            'paid_by': 'A',
            'is_tenant_paying': rented,
            'distributions': [
              {'name': 'A', 'paid': true, 'value': rented ? 810 : 870},
              {'name': 'B', 'paid': rented, 'value': rented ? 210 : 270},
              for (final name in ['C', 'D', 'E'])
                {'name': name, 'value': rented ? 60 : 120, 'paid': false},
              if (rented)
                {'name': WaterBill.tenant, 'paid': true, 'value': 300},
            ],
          },
      ]),
    );
  }

  final files = {
    for (final name in [
      'session',
      'water_bills',
      'maintenance_expenses',
      'iptu_records',
    ])
      name: fixture(name),
  };
  Household.configure(
    List<String>.from(jsonDecode(utf8.decode(files['session']!))['labels']),
  );
  final bills = jsonDecode(utf8.decode(files['water_bills']!)) as List;
  final currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
  final total = bills.fold<double>(0, (sum, b) => sum + b['amount']);
  final siblings = [
    Household.second,
    Household.third,
    Household.fourth,
    Household.fifth,
  ];
  final due = bills
      .expand((b) => b['distributions'] as List)
      .where((d) => siblings.contains(d['name']) && d['paid'] == false)
      .fold<double>(0, (sum, d) => sum + d['value']);
  // This audit assumes the payer advanced every water bill in full.
  assert(bills.every((b) => b['paid_by'] == Household.payer));
  test('Confere os rateios em centavos e gera os relatórios em PDF', () async {
    final rows = bills
        .cast<Map<String, dynamic>>()
        .map(WaterBill.fromMap)
        .toList();
    for (var i = 0; i < rows.length; i++) {
      expect(
        rows[i].distributions,
        bills[i]['distributions'],
        reason: 'Conta $i',
      );
    }
    final summary = WaterSummary(rows);
    expect(
      summary.own + summary.tenant + summary.received + summary.due,
      closeTo(total, 0.00001),
    );
    final documents = {
      'agua': ReportHelper.buildWaterSummary(rows),
      if (rows.isNotEmpty) 'conta': ReportHelper.buildWaterBill(rows.first),
      'geral': ReportHelper.buildStatement(
        waterBills: rows,
        expenses: [],
        iptuRecords: [],
      ),
    };
    for (final entry in documents.entries) {
      final bytes = await entry.value.save();
      expect(bytes.length, greaterThan(500));
      if (dir != null && Platform.environment['AUDIT_PDF'] == '1') {
        final target = File('output/pdf/${entry.key}.pdf');
        await target.parent.create(recursive: true);
        await target.writeAsBytes(bytes);
      }
    }
  });
  for (final screen in [
    const WaterReportScreen(),
    const GeneralReportScreen(),
    const WaterBillHistoryScreen(),
  ]) {
    testWidgets('Auditoria local ${screen.runtimeType}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await http.runWithClient(
        () async {
          await tester.pumpWidget(MaterialApp(home: screen));
          await tester.pumpAndSettle();
          final printed = tester
              .widgetList<Text>(find.byType(Text))
              .map((t) => t.data ?? '')
              .where((s) => s.contains(r'R$'))
              .take(6)
              .toList();
          await tester.pumpWidget(const SizedBox());
          final expected = currency.format(due);
          if (screen is WaterReportScreen) {
            expect(
              [
                printed
                    .firstWhere((s) => s.startsWith('Total Pago por '))
                    .split(': ')
                    .last,
                printed
                    .firstWhere((s) => s.startsWith('Total a cobrar'))
                    .split(': ')
                    .last,
              ],
              [currency.format(total), expected],
              reason: 'Desembolso integral e saldo dos irmãos',
            );
          } else if (screen is GeneralReportScreen) {
            expect(
              printed[1],
              expected,
              reason: 'Saldo de água no relatório geral',
            );
          } else {
            expect(
              printed.first,
              expected,
              reason: 'Saldo de água no histórico',
            );
          }
        },
        () => MockClient((r) async {
          if (r.method != 'GET') throw StateError('Somente leitura');
          return http.Response.bytes(files[r.url.pathSegments.last]!, 200);
        }),
      );
    });
  }
}
