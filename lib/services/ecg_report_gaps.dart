/// Gap detection for ECG report time series.
library;

/// One timestamp jump that is longer than the normal sample interval.
class EcgReportGap {
  const EcgReportGap({
    required this.startIndex,
    required this.endIndex,
    required this.startSeconds,
    required this.endSeconds,
    required this.expectedIntervalSeconds,
  });

  /// Index of the last sample before the gap.
  final int startIndex;

  /// Index of the first sample after the gap.
  final int endIndex;

  final double startSeconds;
  final double endSeconds;

  /// The normal sample interval at this point in the recording.
  final double expectedIntervalSeconds;

  /// Elapsed time from the last sample before the gap to the first after.
  double get durationSeconds => endSeconds - startSeconds;

  /// Time missing beyond one normal sample interval.
  double get missingSeconds =>
      (durationSeconds - expectedIntervalSeconds).clamp(0, double.infinity).toDouble();
}

/// Result of scanning one timestamp series for gaps.
class EcgReportGapScan {
  const EcgReportGapScan({
    required this.medianIntervalSeconds,
    required this.thresholdSeconds,
    required this.gaps,
  });

  final double medianIntervalSeconds;
  final double thresholdSeconds;
  final List<EcgReportGap> gaps;

  bool get hasGaps => gaps.isNotEmpty;

  double get totalMissingSeconds =>
      gaps.fold(0, (total, gap) => total + gap.missingSeconds);
}

/// Finds timestamp jumps longer than [gapFactor] times the median interval.
///
/// The lower median is used so a recording with many gaps does not raise the
/// threshold above the gaps themselves.
EcgReportGapScan detectEcgReportGaps(
  List<double> timesSeconds, {
  double gapFactor = 2,
}) {
  assert(gapFactor > 0);

  final deltas = <double>[];
  for (var i = 1; i < timesSeconds.length; i++) {
    final delta = timesSeconds[i] - timesSeconds[i - 1];
    if (delta > 0 && delta.isFinite) deltas.add(delta);
  }
  if (deltas.isEmpty) {
    return const EcgReportGapScan(
      medianIntervalSeconds: 0,
      thresholdSeconds: 0,
      gaps: [],
    );
  }

  deltas.sort();
  final median = deltas[(deltas.length - 1) ~/ 2];
  final threshold = median * gapFactor;
  final gaps = <EcgReportGap>[];

  for (var i = 1; i < timesSeconds.length; i++) {
    final delta = timesSeconds[i] - timesSeconds[i - 1];
    if (delta.isFinite && delta > threshold) {
      gaps.add(EcgReportGap(
        startIndex: i - 1,
        endIndex: i,
        startSeconds: timesSeconds[i - 1],
        endSeconds: timesSeconds[i],
        expectedIntervalSeconds: median,
      ));
    }
  }

  return EcgReportGapScan(
    medianIntervalSeconds: median,
    thresholdSeconds: threshold,
    gaps: gaps,
  );
}
