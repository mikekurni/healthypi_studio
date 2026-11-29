import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_cell.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_series.dart';

/// One row on a 6x1 page.
class EcgReport6x1Cell {
  const EcgReport6x1Cell({
    required this.lead,
    required this.row,
    required this.startSeconds,
    required this.endSeconds,
  });

  final EcgLead lead;
  final int row;
  final double startSeconds;
  final double endSeconds;
}

/// Builds the six full-width rows for one 6x1 page.
List<EcgReport6x1Cell> ecgReport6x1Cells({
  required List<EcgLead> leads,
  required double pageStartSeconds,
  required double speedMmPerSec,
}) {
  final pageSeconds = ecgReportPageSeconds(speedMmPerSec);
  return [
    for (var row = 0; row < leads.length; row++)
      EcgReport6x1Cell(
        lead: leads[row],
        row: row,
        startSeconds: pageStartSeconds,
        endSeconds: pageStartSeconds + pageSeconds,
      ),
  ];
}

/// A4 landscape 6x1 page with one lead per full-width row.
pw.Page ecgReport6x1Page({
  required EcgReportSeries series,
  required pw.Font font,
  required double speedMmPerSec,
  required double gainMmPerMv,
  required List<EcgLead> leads,
  required String title,
  double pageStartSeconds = 0,
  pw.Widget? header,
  pw.Widget? footer,
}) {
  final cells = ecgReport6x1Cells(
    leads: leads,
    pageStartSeconds: pageStartSeconds,
    speedMmPerSec: speedMmPerSec,
  );

  return pw.Page(
    pageFormat: PdfPageFormat.a4.landscape,
    build: (context) => pw.Padding(
      padding: const pw.EdgeInsets.only(
        left: kEcgReportHorizontalMarginPt,
        right: kEcgReportHorizontalMarginPt,
        top: kEcgReportTopMarginPt,
        bottom: kEcgReportBottomMarginPt,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.SizedBox(
            height: kEcgReportHeaderHeightPt,
            child: header ?? _defaultHeader(font, title),
          ),
          pw.Expanded(
            child: pw.Column(
              children: [
                for (final cell in cells)
                  pw.Expanded(
                    child: ecgReportLeadCell(
                      series: series,
                      lead: cell.lead,
                      startSeconds: cell.startSeconds,
                      endSeconds: cell.endSeconds,
                      font: font,
                      speedMmPerSec: speedMmPerSec,
                      gainMmPerMv: gainMmPerMv,
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(
            height: kEcgReportFooterHeightPt,
            child: footer ?? pw.SizedBox(),
          ),
        ],
      ),
    ),
  );
}

/// 6x1 page for the six limb leads.
pw.Page ecgReport6x1LimbPage({
  required EcgReportSeries series,
  required pw.Font font,
  required double speedMmPerSec,
  required double gainMmPerMv,
  double pageStartSeconds = 0,
  pw.Widget? header,
  pw.Widget? footer,
}) =>
    ecgReport6x1Page(
      series: series,
      font: font,
      speedMmPerSec: speedMmPerSec,
      gainMmPerMv: gainMmPerMv,
      leads: kEcgReportLimbLeads,
      title: '6x1 Limb Leads ECG Report',
      pageStartSeconds: pageStartSeconds,
      header: header,
      footer: footer,
    );

/// 6x1 page for the six chest leads.
///
/// V1 is recorded. V2-V6 keep the grid and a flat baseline, labelled
/// `Not recorded`.
pw.Page ecgReport6x1ChestPage({
  required EcgReportSeries series,
  required pw.Font font,
  required double speedMmPerSec,
  required double gainMmPerMv,
  double pageStartSeconds = 0,
  pw.Widget? header,
  pw.Widget? footer,
}) =>
    ecgReport6x1Page(
      series: series,
      font: font,
      speedMmPerSec: speedMmPerSec,
      gainMmPerMv: gainMmPerMv,
      leads: kEcgReportChestLeads,
      title: '6x1 Chest Leads ECG Report',
      pageStartSeconds: pageStartSeconds,
      header: header,
      footer: footer,
    );

pw.Widget _defaultHeader(pw.Font font, String title) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            font: font,
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
