import 'ecg_report_gaps.dart';
import 'ecg_report_layout.dart';

/// One mapped point in PDF coordinates.
class EcgReportPoint {
  const EcgReportPoint(this.xPt, this.yPt);

  final double xPt;
  final double yPt;
}

/// A lead trace split into continuous pen strokes.
///
/// A new segment starts at a sample gap or at an invalid sample, so the
/// renderer never draws a line across missing data.
class EcgReportTrace {
  const EcgReportTrace({required this.segments, required this.clipped});

  final List<List<EcgReportPoint>> segments;

  /// True when at least one sample was clamped to the cell edge.
  final bool clipped;

  bool get isEmpty => segments.isEmpty;
}

/// Maps mV samples and timestamps to PDF points for one lead cell.
///
/// [topPt] and [bottomPt] are the cell bounds. The trace is clamped to them so
/// one lead cannot draw into the next row.
EcgReportTrace buildEcgReportTrace({
  required List<double> samplesMv,
  required List<double> timesSeconds,
  required double speedMmPerSec,
  required double gainMmPerMv,
  required double baselinePt,
  required double topPt,
  required double bottomPt,
  double gapFactor = 2,
}) {
  assert(samplesMv.length == timesSeconds.length);
  assert(topPt <= bottomPt);
  assert(speedMmPerSec > 0);
  assert(gainMmPerMv > 0);

  if (samplesMv.isEmpty) {
    return const EcgReportTrace(segments: [], clipped: false);
  }

  final gapScan = detectEcgReportGaps(timesSeconds, gapFactor: gapFactor);
  final gapEnds = gapScan.gaps.map((gap) => gap.endIndex).toSet();
  final segments = <List<EcgReportPoint>>[];
  var current = <EcgReportPoint>[];
  var clipped = false;

  for (var i = 0; i < samplesMv.length; i++) {
    final sample = samplesMv[i];
    final time = timesSeconds[i];
    if (!sample.isFinite || !time.isFinite) {
      if (current.isNotEmpty) {
        segments.add(current);
        current = <EcgReportPoint>[];
      }
      continue;
    }

    if (gapEnds.contains(i)) {
      if (current.isNotEmpty) {
        segments.add(current);
        current = <EcgReportPoint>[];
      }
    }

    final x = ecgReportSecondsToPt(time, speedMmPerSec);
    final rawY = baselinePt - ecgReportMvToPt(sample, gainMmPerMv);
    final y = rawY.clamp(topPt, bottomPt).toDouble();
    if (y != rawY) clipped = true;
    current.add(EcgReportPoint(x, y));
  }

  if (current.isNotEmpty) segments.add(current);
  return EcgReportTrace(segments: segments, clipped: clipped);
}

/// Flat baseline for a lead that was not recorded.
EcgReportTrace flatEcgReportTrace({
  required double widthPt,
  required double baselinePt,
}) {
  assert(widthPt >= 0);
  return EcgReportTrace(
    segments: [
      [EcgReportPoint(0, baselinePt), EcgReportPoint(widthPt, baselinePt)],
    ],
    clipped: false,
  );
}
