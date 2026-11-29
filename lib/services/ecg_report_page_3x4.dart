import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_cell.dart';
import 'ecg_report_grid.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_series.dart';

/// One lead cell on the 3x4 page.
class EcgReport3x4Cell {
  const EcgReport3x4Cell({
    required this.lead,
    required this.row,
    required this.column,
    required this.startSeconds,
    required this.endSeconds,
  });

  final EcgLead lead;
  final int row;
  final int column;
  final double startSeconds;
  final double endSeconds;
}

/// Cell placement and time windows for one 3x4 page.
class EcgReport3x4Layout {
  const EcgReport3x4Layout({
    required this.leadCells,
    required this.rhythm,
    required this.pageStartSeconds,
    required this.pageEndSeconds,
  });

  final List<EcgReport3x4Cell> leadCells;
  final EcgReport3x4Cell rhythm;
  final double pageStartSeconds;
  final double pageEndSeconds;
}

/// Builds the 12 lead cells and the full-width rhythm strip.
EcgReport3x4Layout ecgReport3x4Layout({
  required double pageStartSeconds,
  required double speedMmPerSec,
}) {
  final columnSeconds = ecgReportSecondsPerColumn(speedMmPerSec);
  final leadCells = <EcgReport3x4Cell>[];

  for (var row = 0; row < kEcgReport3x4Rows.length; row++) {
    for (var column = 0; column < kEcgReportColumnCount; column++) {
      final start = pageStartSeconds + column * columnSeconds;
      leadCells.add(EcgReport3x4Cell(
        lead: kEcgReport3x4Rows[row][column],
        row: row,
        column: column,
        startSeconds: start,
        endSeconds: start + columnSeconds,
      ));
    }
  }

  final pageEnd = pageStartSeconds + ecgReportPageSeconds(speedMmPerSec);
  return EcgReport3x4Layout(
    leadCells: leadCells,
    rhythm: EcgReport3x4Cell(
      lead: kEcgReportRhythmLead,
      row: kEcgReport3x4Rows.length,
      column: 0,
      startSeconds: pageStartSeconds,
      endSeconds: pageEnd,
    ),
    pageStartSeconds: pageStartSeconds,
    pageEndSeconds: pageEnd,
  );
}

/// A4 landscape page with three lead rows and a lead II rhythm strip.
pw.Page ecgReport3x4Page({
  required EcgReportSeries series,
  required pw.Font font,
  required double speedMmPerSec,
  required double gainMmPerMv,
  double pageStartSeconds = 0,
  pw.Widget? header,
  pw.Widget? footer,
}) {
  final layout = ecgReport3x4Layout(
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
            child: header ?? _defaultHeader(font),
          ),
          pw.Expanded(
            child: pw.Stack(
              children: [
                pw.Positioned.fill(
                  child: pw.Column(
                    children: [
                      for (var row = 0; row < kEcgReport3x4Rows.length; row++)
                        pw.Expanded(
                          child: pw.Row(
                            children: [
                              for (
                                var column = 0;
                                column < kEcgReportColumnCount;
                                column++
                              )
                                pw.Expanded(
                                  child: ecgReportLeadCell(
                                    series: series,
                                    lead: layout
                                        .leadCells[row * kEcgReportColumnCount +
                                            column]
                                        .lead,
                                    startSeconds: layout
                                        .leadCells[row * kEcgReportColumnCount +
                                            column]
                                        .startSeconds,
                                    endSeconds: layout
                                        .leadCells[row * kEcgReportColumnCount +
                                            column]
                                        .endSeconds,
                                    font: font,
                                    speedMmPerSec: speedMmPerSec,
                                    gainMmPerMv: gainMmPerMv,
                                    showCalibration: column == 0,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      pw.Expanded(
                        child: ecgReportLeadCell(
                          series: series,
                          lead: layout.rhythm.lead,
                          startSeconds: layout.rhythm.startSeconds,
                          endSeconds: layout.rhythm.endSeconds,
                          font: font,
                          speedMmPerSec: speedMmPerSec,
                          gainMmPerMv: gainMmPerMv,
                          showCalibration: true,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    painter: (canvas, size) {
                      canvas.setStrokeColor(ecgReportGridMajorColor);
                      canvas.setLineWidth(kEcgReportGridLineWidthPt * 2.4);
                      for (var i = 1; i < kEcgReportColumnCount; i++) {
                        final x = size.x * i / kEcgReportColumnCount;
                        canvas.drawLine(x, 0, x, size.y);
                      }
                      canvas.strokePath();
                    },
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

pw.Widget _defaultHeader(pw.Font font) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Text(
      '3x4 Simultaneous ECG Report',
      style: pw.TextStyle(
        font: font,
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  ],
);
