import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_baseline.dart';
import 'ecg_report_calibration.dart';
import 'ecg_report_grid.dart';
import 'ecg_report_labels.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_series.dart';
import 'ecg_report_trace_renderer.dart';

/// One lead cell with grid, trace, optional calibration pulse, and label.
///
/// The trace starts after the pulse so the two never overlap.
pw.Widget ecgReportLeadCell({
  required EcgReportSeries series,
  required EcgLead lead,
  required double startSeconds,
  required double endSeconds,
  required double speedMmPerSec,
  required double gainMmPerMv,
  required pw.Font font,
  bool showCalibration = true,
}) {
  return pw.Stack(
    children: [
      pw.Positioned.fill(
        child: pw.CustomPaint(
          painter: (canvas, size) {
            final fullCell = EcgReportCellRect(
              leftPt: 0,
              bottomPt: 0,
              widthPt: size.x,
              heightPt: size.y,
            );
            paintEcgReportGrid(canvas, size);

            final pulseWidth =
                showCalibration ? ecgReportCalibrationWidthPt(speedMmPerSec) : 0.0;
            final traceLeft = pulseWidth < size.x ? pulseWidth : 0.0;
            final traceCell = EcgReportCellRect(
              leftPt: traceLeft,
              bottomPt: 0,
              widthPt: size.x - traceLeft,
              heightPt: size.y,
            );

            paintEcgReportTrace(
              canvas,
              series,
              lead: lead,
              cell: traceCell,
              startSeconds: startSeconds,
              endSeconds: endSeconds,
              speedMmPerSec: speedMmPerSec,
              gainMmPerMv: gainMmPerMv,
            );

            if (showCalibration) {
              final baselineMv = series.baselineMv(
                lead,
                startSeconds: startSeconds,
                endSeconds: endSeconds,
              );
              final baselinePt = ecgReportBaselinePt(
                cellCenterPt: fullCell.centerPt,
                baselineMv: baselineMv,
                gainMmPerMv: gainMmPerMv,
              );
              paintEcgReportCalibrationPulse(
                canvas,
                fullCell,
                baselinePt: baselinePt,
                speedMmPerSec: speedMmPerSec,
                gainMmPerMv: gainMmPerMv,
              );
            }
          },
        ),
      ),
      pw.Positioned(
        left: 2,
        top: 2,
        child: ecgReportLeadLabel(
          lead: lead,
          font: font,
          available: series.lead(lead).available,
        ),
      ),
    ],
  );
}
