import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'models.dart';

/// فاتورة بعرض ورق الكاشير 80 مم.
Future<Uint8List> buildInvoice(Request request) async {
  final font =
      pw.Font.ttf(await rootBundle.load('assets/Amiri-Regular.ttf'));
  final document = pw.Document();

  pw.Widget row(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label),
            pw.SizedBox(width: 8),
            pw.Expanded(child: pw.Text(value, textAlign: pw.TextAlign.left)),
          ],
        ),
      );

  document.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80.copyWith(
          marginLeft: 12, marginRight: 12, marginTop: 12, marginBottom: 12),
      theme: pw.ThemeData.withFont(base: font, bold: font),
      textDirection: pw.TextDirection.rtl,
      build: (_) => pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(request.venue.name,
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 16)),
          pw.Text('${request.title} رقم ${request.number}',
              textAlign: pw.TextAlign.center),
          pw.Divider(),
          // الفاتورة بتروح مع الطلب، فما منطبع اسم مرسل ما بده ينذكر
          if (!_hidden(request)) row('الاسم', request.name),
          if (!_hidden(request)) row('الهاتف', request.phone),
          for (final d in request.details) row(d[0], d[1]),
          if (request.note.isNotEmpty) row('ملاحظة', request.note),
          row('الحالة', request.statusText),
          pw.Divider(),
          pw.Text('ريفو - Rivo', textAlign: pw.TextAlign.center),
        ],
      ),
    ),
  );
  return document.save();
}

bool _hidden(Request r) => r is Order && (r.recipient?.hideSender ?? false);

class InvoiceButtons extends StatelessWidget {
  final Request request;
  const InvoiceButtons(this.request, {super.key});

  Future<void> run(
      BuildContext context, Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger
          .showSnackBar(SnackBar(content: Text('ما زبطت الفاتورة: $e')));
    }
  }

  void share(BuildContext context) => run(context, () async {
        await Printing.sharePdf(
            bytes: await buildInvoice(request),
            filename: 'invoice-${request.number}.pdf');
      });

  void printIt(BuildContext context) => run(context, () async {
        await Printing.layoutPdf(
            format: PdfPageFormat.roll80,
            onLayout: (_) => buildInvoice(request));
      });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: () => share(context),
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('فاتورة PDF'),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: () => printIt(context),
              icon: const Icon(Icons.print),
              label: const Text('طباعة'),
            ),
          ),
        ],
      );
}
