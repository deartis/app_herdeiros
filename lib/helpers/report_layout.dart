import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Shared A4 layout for the app's printable statements.
class ReportLayout {
  static const ink = PdfColor.fromInt(0xff19294a);
  static const muted = PdfColor.fromInt(0xff53647c);
  static const teal = PdfColor.fromInt(0xff007766);
  static const mint = PdfColor.fromInt(0xff86e6cf);
  static const fog = PdfColor.fromInt(0xfff2f6fa);
  static const rule = PdfColor.fromInt(0xffdae3ed);
  static const white = PdfColors.white;
  static final _brl = NumberFormat.simpleCurrency(locale: 'pt_BR');
  static String money(num value) =>
      _brl.format(value).replaceAll('\u00a0', ' ');
  static String date(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
  static String period(Iterable<DateTime> dates) {
    final sorted = dates.toList()..sort();
    if (sorted.isEmpty) return 'Sem lançamentos';
    if (sorted.first == sorted.last) return date(sorted.first);
    return '${date(sorted.first)} a ${date(sorted.last)}';
  }

  final bold = pw.Font.helveticaBold();
  final regular = pw.Font.helvetica();
  final doc = pw.Document();
  final emitted = date(DateTime.now());
  pw.Widget txt(
    String text, {
    double size = 11,
    bool strong = false,
    PdfColor color = ink,
    bool right = false,
  }) => pw.Text(
    text,
    textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
    style: pw.TextStyle(
      font: strong ? bold : regular,
      fontSize: size,
      color: color,
    ),
  );
  pw.Widget gap(double height) => pw.SizedBox(height: height);
  pw.Widget pair(pw.Widget left, pw.Widget right) => pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Expanded(child: left),
      right,
    ],
  );
  pw.Widget line() => pw.Container(height: 0.7, color: rule);
  pw.Widget _header(pw.Context c) => pw.Column(
    children: [
      pair(
        pw.Row(
          children: [
            pw.Container(
              width: 24,
              height: 24,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                color: teal,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: txt('H', size: 16, strong: true, color: white),
            ),
            pw.SizedBox(width: 9),
            txt('HERDEIROS', size: 11, strong: true),
          ],
        ),
        txt('Emitido em $emitted', size: 10, color: muted),
      ),
      gap(12),
      line(),
      gap(19),
    ],
  );
  pw.Widget _footer(pw.Context c) => pw.Column(
    children: [
      gap(12),
      line(),
      gap(9),
      pair(
        txt('Controle de despesas familiares', size: 9, color: muted),
        txt('Página ${c.pageNumber} de ${c.pagesCount}', size: 9, color: muted),
      ),
    ],
  );
  void pages(List<pw.Widget> widgets) {
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        maxPages: 200,
        margin: const pw.EdgeInsets.fromLTRB(38, 30, 38, 27),
        header: _header,
        footer: _footer,
        build: (_) => widgets,
      ),
    );
  }

  pw.Widget title(String name, String detail) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      txt(name, size: 25, strong: true),
      gap(5),
      txt(detail, color: muted),
      gap(18),
    ],
  );
  pw.Widget highlight(String label, num amount, String note) => pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.symmetric(horizontal: 21, vertical: 16),
    decoration: pw.BoxDecoration(
      color: ink,
      borderRadius: pw.BorderRadius.circular(10),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        txt(label.toUpperCase(), size: 10, strong: true, color: mint),
        gap(5),
        txt(money(amount), size: 29, strong: true, color: white),
        gap(6),
        txt(note, color: white, size: 10.5),
      ],
    ),
  );
  pw.Widget section(String name) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 21, bottom: 10),
    child: txt(name, size: 15, strong: true),
  );

  pw.Widget table(
    List<String> headers,
    List<List<String>> rows, {
    List<String>? total,
    List<double>? widths,
    int left = 1,
    bool dense = false,
    bool status = false,
  }) {
    pw.TableRow row(
      List<String> values, {
      int index = 0,
      bool head = false,
      bool sum = false,
    }) {
      final fill = head
          ? ink
          : sum
          ? const PdfColor.fromInt(0xffdff5ef)
          : index.isOdd
          ? fog
          : white;
      return pw.TableRow(
        repeat: head,
        decoration: pw.BoxDecoration(color: fill),
        children: [
          for (int i = 0; i < values.length; i++)
            pw.Padding(
              padding: pw.EdgeInsets.symmetric(
                horizontal: dense ? 7 : 10,
                vertical: dense ? 2.55 : 8,
              ),
              child: txt(
                values[i],
                right: i >= left,
                strong: head || sum || (!dense && i == values.length - 1),
                color: head
                    ? white
                    : sum
                    ? teal
                    : status && i == values.length - 1
                    ? (values[i] == 'Pendente'
                          ? const PdfColor.fromInt(0xff9c5100)
                          : teal)
                    : ink,
                size: head
                    ? (dense ? 9 : 10)
                    : dense
                    ? 9.5
                    : 11,
              ),
            ),
        ],
      );
    }

    return pw.Table(
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      columnWidths: {
        for (int i = 0; i < headers.length; i++)
          i: pw.FlexColumnWidth(widths?[i] ?? 1),
      },
      children: [
        row(headers, head: true),
        for (var i = 0; i < rows.length; i++) row(rows[i], index: i),
        if (total != null) row(total, sum: true),
      ],
    );
  }

  pw.Widget note(String message) => pw.Container(
    margin: const pw.EdgeInsets.only(top: 18),
    padding: const pw.EdgeInsets.all(12),
    width: double.infinity,
    decoration: const pw.BoxDecoration(
      color: fog,
      border: pw.Border(left: pw.BorderSide(color: teal, width: 3)),
    ),
    child: txt(message, color: muted, size: 10),
  );
}
