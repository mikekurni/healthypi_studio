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
/// PDF y increases upward. [bottomPt] and [topPt] are the cell bounds; the
/// trace is clamped to them so one lead cannot draw into the next row.
EcgReportTrace buildEcgReportTrace({
  required List<double> samplesMv,
  required List<double> timesSeconds,
  required double speedMmPerSec,
  required double gainMmPerMv,
  required double baselinePt,
  required double bottomPt,
  required double topPt,
  double gapFactor = 2,
}) {
  assert(samplesMv.length == timesSeconds.length);
  assert(bottomPt <= topPt);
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
    final rawY = baselinePt + ecgReportMvToPt(sample, gainMmPerMv);
    final y = rawY.clamp(bottomPt, topPt).toDouble();
    if (y != rawY) clipped = true;
    current.add(EcgReportPoint(x, y));
  }

  if (current.isNotEmpty) segments.add(current);
  return EcgReportTrace(segments: segments, clipped: clipped);
}

/// Builds one cell trace, using only samples inside [startSeconds, endSeconds).
///
/// Cell time starts at zero, so the first sample maps to the cell's left edge.
EcgReportTrace buildEcgReportCellTrace({
  required List<double> samplesMv,
  required List<double> timesSeconds,
  required double startSeconds,
  required double endSeconds,
  required double speedMmPerSec,
  required double gainMmPerMv,
  required double baselinePt,
  required double bottomPt,
  required double topPt,
  double gapFactor = 2,
}) {
  assert(endSeconds >= startSeconds);
  final count = samplesMv.length < timesSeconds.length
      ? samplesMv.length
      : timesSeconds.length;
  final cellSamples = <double>[];
  final cellTimes = <double>[];

  for (var i = 0; i < count; i++) {
    final time = timesSeconds[i];
    if (time < startSeconds || time >= endSeconds) continue;
    cellSamples.add(samplesMv[i]);
    cellTimes.add(time - startSeconds);
  }

  return buildEcgReportTrace(
    samplesMv: cellSamples,
    timesSeconds: cellTimes,
    speedMmPerSec: speedMmPerSec,
    gainMmPerMv: gainMmPerMv,
    baselinePt: baselinePt,
    bottomPt: bottomPt,
    topPt: topPt,
    gapFactor: gapFactor,
  );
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
