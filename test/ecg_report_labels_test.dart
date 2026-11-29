import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_labels.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('available leads show only their label', () {
    expect(ecgReportLeadLabelText(EcgLead.i), 'I');
    expect(ecgReportLeadLabelText(EcgLead.iii), 'III');
    expect(ecgReportLeadLabelText(EcgLead.v1), 'V1');
  });

  test('missing leads say Not recorded', () {
    for (final lead in [
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ]) {
      expect(ecgReportLeadLabelText(lead), '${lead.label}  Not recorded');
      expect(ecgReportLeadLabelText(lead), contains('Not recorded'));
    }
  });

  test('available leads never say Not recorded', () {
    for (final lead in EcgLead.values.where((lead) => lead.isAvailable)) {
      expect(ecgReportLeadLabelText(lead), isNot(contains('Not recorded')));
    }
  });

  test('a supported lead can be marked unavailable by the series', () {
    expect(ecgReportLeadLabelText(EcgLead.iii, available: false),
        'III  Not recorded');
    expect(ecgReportLeadLabelText(EcgLead.iii), 'III');
  });

  test('missing label is dark red and available label is black', () {
    expect(ecgReportMissingLabelColor.red, greaterThan(0.5));
    expect(ecgReportMissingLabelColor.green, lessThan(0.3));
    expect(ecgReportLeadLabelColor.red, 0);
    expect(ecgReportLeadLabelColor.green, 0);
    expect(ecgReportLeadLabelColor.blue, 0);
  });

  test('all lead labels render into a PDF page', () async {
    final font = pw.Font.helvetica();
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat(200, 400),
      build: (context) => pw.Column(
        children: [
          for (final lead in EcgLead.values)
            ecgReportLeadLabel(lead: lead, font: font),
        ],
      ),
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
