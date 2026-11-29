import 'package:pdf/pdf.dart';

import 'ecg_report_layout.dart';
import 'ecg_report_trace.dart';
import 'ecg_report_trace_renderer.dart';

/// One calibration pulse: 1 mV tall and 200 ms wide.
class EcgReportCalibrationPulse {
  const EcgReportCalibrationPulse({
    required this.xPt,
    required this.baselinePt,
    required this.widthPt,
    required this.heightPt,
  });

  final double xPt;
  final double baselinePt;
  final double widthPt;
  final double heightPt;

  double get topPt => baselinePt + heightPt;

  /// Baseline, top-left, top-right, baseline-right.
  List<EcgReportPoint> get points => [
        EcgReportPoint(xPt, baselinePt),
        EcgReportPoint(xPt, topPt),
        EcgReportPoint(xPt + widthPt, topPt),
        EcgReportPoint(xPt + widthPt, baselinePt),
      ];
}

/// Builds the calibration pulse geometry for the current speed and gain.
EcgReportCalibrationPulse ecgReportCalibrationPulse({
  required double xPt,
  required double baselinePt,
  required double speedMmPerSec,
  required double gainMmPerMv,
}) {
  assert(speedMmPerSec > 0);
  assert(gainMmPerMv > 0);
  return EcgReportCalibrationPulse(
    xPt: xPt,
    baselinePt: baselinePt,
    widthPt: ecgReportCalibrationWidthPt(speedMmPerSec),
    heightPt: ecgReportCalibrationHeightPt(gainMmPerMv),
  );
}

/// Draws the calibration pulse inside [cell], clipped to the cell bounds.
void paintEcgReportCalibrationPulse(
  PdfGraphics canvas,
  EcgReportCellRect cell, {
  required double baselinePt,
  required double speedMmPerSec,
  required double gainMmPerMv,
  double xOffsetPt = 0,
  PdfColor? color,
}) {
  final pulse = ecgReportCalibrationPulse(
    xPt: cell.leftPt + xOffsetPt,
    baselinePt: baselinePt,
    speedMmPerSec: speedMmPerSec,
    gainMmPerMv: gainMmPerMv,
  );

  canvas.saveContext();
  clipEcgReportCell(canvas, cell);

  canvas
    ..setStrokeColor(color ?? ecgReportTraceColor)
    ..setLineWidth(kEcgReportTraceLineWidthPt)
    ..setLineCap(PdfLineCap.square)
    ..setLineJoin(PdfLineJoin.miter);

  final points = pulse.points;
  canvas.moveTo(points.first.xPt, points.first.yPt);
  for (var i = 1; i < points.length; i++) {
    canvas.lineTo(points[i].xPt, points[i].yPt);
  }
  canvas.strokePath();
  canvas.restoreContext();
}
