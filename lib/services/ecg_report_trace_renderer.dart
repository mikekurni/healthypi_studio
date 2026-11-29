import 'package:pdf/pdf.dart';

import 'ecg_report_baseline.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_series.dart';
import 'ecg_report_trace.dart';

/// Trace colour on the report paper.
final PdfColor ecgReportTraceColor = PdfColor.fromHex('#000000');

/// Rectangle of one lead cell in PDF coordinates.
///
/// [bottomPt] is the lower edge; y increases upward.
class EcgReportCellRect {
  const EcgReportCellRect({
    required this.leftPt,
    required this.bottomPt,
    required this.widthPt,
    required this.heightPt,
  });

  final double leftPt;
  final double bottomPt;
  final double widthPt;
  final double heightPt;

  double get rightPt => leftPt + widthPt;
  double get topPt => bottomPt + heightPt;
  double get centerPt => bottomPt + heightPt / 2;
}

/// Trace for one lead cell, including the flat fallback.
EcgReportTrace ecgReportTraceForCell(
  EcgReportSeries series, {
  required EcgLead lead,
  required EcgReportCellRect cell,
  required double startSeconds,
  required double endSeconds,
  required double speedMmPerSec,
  required double gainMmPerMv,
}) {
  final leadSeries = series.lead(lead);
  if (!leadSeries.available) {
    return flatEcgReportTrace(
      widthPt: cell.widthPt,
      baselinePt: cell.centerPt,
    );
  }

  final baselineMv = series.baselineMv(
    lead,
    startSeconds: startSeconds,
    endSeconds: endSeconds,
  );
  final baselinePt = ecgReportBaselinePt(
    cellCenterPt: cell.centerPt,
    baselineMv: baselineMv,
    gainMmPerMv: gainMmPerMv,
  );

  final trace = buildEcgReportCellTrace(
    samplesMv: leadSeries.samplesMv,
    timesSeconds: series.timesSeconds,
    startSeconds: startSeconds,
    endSeconds: endSeconds,
    speedMmPerSec: speedMmPerSec,
    gainMmPerMv: gainMmPerMv,
    baselinePt: baselinePt,
    bottomPt: cell.bottomPt,
    topPt: cell.topPt,
  );

  if (trace.isEmpty) {
    return flatEcgReportTrace(
      widthPt: cell.widthPt,
      baselinePt: cell.centerPt,
    );
  }
  return trace;
}

/// Restricts all further drawing to [cell].
void clipEcgReportCell(PdfGraphics canvas, EcgReportCellRect cell) {
  canvas
    ..moveTo(cell.leftPt, cell.bottomPt)
    ..lineTo(cell.rightPt, cell.bottomPt)
    ..lineTo(cell.rightPt, cell.topPt)
    ..lineTo(cell.leftPt, cell.topPt)
    ..closePath()
    ..clipPath();
}

/// Draws one lead trace inside [cell], clipped to the cell bounds.
void paintEcgReportTrace(
  PdfGraphics canvas,
  EcgReportSeries series, {
  required EcgLead lead,
  required EcgReportCellRect cell,
  required double startSeconds,
  required double endSeconds,
  required double speedMmPerSec,
  required double gainMmPerMv,
  PdfColor? color,
}) {
  final trace = ecgReportTraceForCell(
    series,
    lead: lead,
    cell: cell,
    startSeconds: startSeconds,
    endSeconds: endSeconds,
    speedMmPerSec: speedMmPerSec,
    gainMmPerMv: gainMmPerMv,
  );

  canvas.saveContext();
  clipEcgReportCell(canvas, cell);

  canvas
    ..setStrokeColor(color ?? ecgReportTraceColor)
    ..setLineWidth(kEcgReportTraceLineWidthPt)
    ..setLineCap(PdfLineCap.round)
    ..setLineJoin(PdfLineJoin.round);

  for (final segment in trace.segments) {
    if (segment.isEmpty) continue;
    final first = segment.first;
    canvas.moveTo(cell.leftPt + first.xPt, first.yPt);
    for (var i = 1; i < segment.length; i++) {
      final point = segment[i];
      canvas.lineTo(cell.leftPt + point.xPt, point.yPt);
    }
  }
  canvas.strokePath();
  canvas.restoreContext();
}
