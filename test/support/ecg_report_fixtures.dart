/// Synthetic ECG series for report tests.
library;

class SyntheticEcg {
  const SyntheticEcg({required this.samplesMv, required this.timesSeconds});

  final List<double> samplesMv;
  final List<double> timesSeconds;
}

/// Constant voltage for [seconds] at [sampleRate].
SyntheticEcg constantWave({
  required double mv,
  double seconds = 1,
  double sampleRate = 500,
}) {
  final count = (seconds * sampleRate).round();
  return SyntheticEcg(
    samplesMv: List<double>.filled(count, mv),
    timesSeconds: [
      for (var i = 0; i < count; i++) i / sampleRate,
    ],
  );
}

/// Square wave with the given peak-to-peak amplitude.
SyntheticEcg squareWave({
  required double peakToPeakMv,
  double seconds = 1,
  double sampleRate = 500,
}) {
  final count = (seconds * sampleRate).round();
  final half = count ~/ 2;
  final amplitude = peakToPeakMv / 2;
  return SyntheticEcg(
    samplesMv: [
      for (var i = 0; i < count; i++) i < half ? amplitude : -amplitude,
    ],
    timesSeconds: [
      for (var i = 0; i < count; i++) i / sampleRate,
    ],
  );
}

/// Adds [gapSeconds] to every timestamp from [atSample] onward.
SyntheticEcg withGap({
  required SyntheticEcg source,
  required int atSample,
  required double gapSeconds,
}) {
  assert(atSample >= 0 && atSample < source.timesSeconds.length);
  return SyntheticEcg(
    samplesMv: source.samplesMv,
    timesSeconds: [
      for (var i = 0; i < source.timesSeconds.length; i++)
        i < atSample ? source.timesSeconds[i] : source.timesSeconds[i] + gapSeconds,
    ],
  );
}
