import 'ecg_report_layout.dart';

/// Median of the finite samples, or zero when there are none.
double medianEcgBaselineMv(Iterable<double> samplesMv) {
  final values = samplesMv.where((value) => value.isFinite).toList()..sort();
  if (values.isEmpty) return 0;

  final middle = values.length ~/ 2;
  if (values.length.isOdd) return values[middle];
  return (values[middle - 1] + values[middle]) / 2;
}

/// Median baseline for one lead cell, using only samples inside the time window.
///
/// The window is half-open: [startSeconds, endSeconds).
double ecgReportCellBaselineMv({
  required List<double> samplesMv,
  required List<double> timesSeconds,
  required double startSeconds,
  required double endSeconds,
}) {
  assert(endSeconds >= startSeconds);
  final count = samplesMv.length < timesSeconds.length
      ? samplesMv.length
      : timesSeconds.length;
  final values = <double>[];

  for (var i = 0; i < count; i++) {
    final time = timesSeconds[i];
    if (time < startSeconds || time >= endSeconds) continue;
    final value = samplesMv[i];
    if (value.isFinite) values.add(value);
  }

  return medianEcgBaselineMv(values);
}

/// PDF y of the zero line that puts [baselineMv] at [cellCenterPt].
double ecgReportBaselinePt({
  required double cellCenterPt,
  required double baselineMv,
  required double gainMmPerMv,
}) =>
    cellCenterPt - ecgReportMvToPt(baselineMv, gainMmPerMv);
