import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models.dart';
import '../plan_share.dart';

/// A printable PDF of [days]. Uses the built-in Helvetica font, so names in
/// other alphabets may not draw.
Future<Uint8List> buildPlanPdf({
  required String title,
  required String subtitle,
  required List<PlanDay> days,
}) {
  final doc = pw.Document(title: title, author: 'CrossGYM');
  final h1 = pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold);
  final h2 = pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold);
  const body = pw.TextStyle(fontSize: 11);
  final muted = pw.TextStyle(fontSize: 10, color: PdfColors.grey700);

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    build: (context) => [
      pw.Text(title, style: h1),
      pw.SizedBox(height: 2),
      pw.Text(subtitle, style: muted),
      pw.SizedBox(height: 14),
      for (final d in days) ...[
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey500)),
          ),
          child: pw.Text('${d.name}  -  ${d.effectiveType.label}', style: h2),
        ),
        pw.SizedBox(height: 6),
        if (d.items.isEmpty) pw.Text('No exercises yet.', style: muted),
        for (var i = 0; i < d.items.length; i++)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Text('${i + 1}. ${exerciseLine(d.items[i])}', style: body),
          ),
        pw.SizedBox(height: 12),
      ],
      pw.Text('Shared from CrossGYM', style: muted),
    ],
  ));
  return doc.save();
}
