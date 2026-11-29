/// Repairs recordings whose timestamps collapsed into flush batches.
///
/// Older recordings stamp every sample in a 100 ms batch with one time. The
/// report maps x by timestamp, so those batches stack vertically. This keeps
/// real gaps but gives duplicate or backwards timestamps one nominal step.
class EcgReportTimestampRepair {
  const EcgReportTimestampRepair({
    required this.timesSeconds,
    required this.repairedSamples,
  });

  final List<double> timesSeconds;
  final int repairedSamples;
}

EcgReportTimestampRepair repairEcgReportTimestamps({
  required List<double> timesSeconds,
  required double sampleRateHz,
}) {
  if (sampleRateHz <= 0) {
    throw ArgumentError.value(sampleRateHz, 'sampleRateHz', 'must be > 0');
  }
  if (timesSeconds.isEmpty) {
    return const EcgReportTimestampRepair(
      timesSeconds: [],
      repairedSamples: 0,
    );
  }

  final step = 1 / sampleRateHz;
  final repaired = <double>[];
  var previous = 0.0;
  var repairedSamples = 0;

  for (var i = 0; i < timesSeconds.length; i++) {
    var time = timesSeconds[i];
    if (!time.isFinite) {
      time = previous + step;
      repairedSamples++;
    } else if (i == 0) {
      if (time < 0) {
        time = 0;
        repairedSamples++;
      }
    } else if (time <= previous) {
      time = previous + step;
      repairedSamples++;
    }

    repaired.add(time);
    previous = time;
  }

  return EcgReportTimestampRepair(
    timesSeconds: repaired,
    repairedSamples: repairedSamples,
  );
}
