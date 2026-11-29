import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_layout.dart';

/// Lead labels on the report paper.
final PdfColor ecgReportLeadLabelColor = PdfColor.fromHex('#000000');
final PdfColor ecgReportMissingLabelColor = PdfColor.fromHex('#B71C1C');

/// Text shown at the top-left of a lead cell.
String ecgReportLeadLabelText(EcgLead lead) =>
    lead.isAvailable ? lead.label : '${lead.label}  Not recorded';

/// Top-left label for a lead cell.
///
/// Missing leads keep their grid and flat baseline, and say `Not recorded` so
/// a flat line is never mistaken for a measured signal.
pw.Widget ecgReportLeadLabel({
  required pw.Font font,
  required EcgLead lead,
  double fontSize = 8,
  PdfColor? color,
}) {
  final missing = !lead.isAvailable;
  return pw.Text(
    ecgReportLeadLabelText(lead),
    style: pw.TextStyle(
      font: font,
      fontSize: fontSize,
      fontWeight: missing ? pw.FontWeight.normal : pw.FontWeight.bold,
      color: color ??
          (missing ? ecgReportMissingLabelColor : ecgReportLeadLabelColor),
    ),
  );
}
