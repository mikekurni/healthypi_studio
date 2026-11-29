/// Synthetic ECG series for report tests.
library;

import 'dart:math' as math;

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


/// ECG-like series with a known rate: P, QRS, and T waves.
SyntheticEcg syntheticEcg({
  double bpm = 60,
  double seconds = 10,
  double sampleRate = 500,
  double amplitudeMv = 1,
  double noiseMv = 0,
  int seed = 1,
}) {
  final random = math.Random(seed);
  final count = (seconds * sampleRate).round();
  final samples = <double>[];
  final times = <double>[];

  double wave(double phase, double center, double width, double height) {
    final z = (phase - center) / width;
    return height * math.exp(-0.5 * z * z);
  }

  for (var i = 0; i < count; i++) {
    final time = i / sampleRate;
    final phase = (time * bpm / 60) % 1;
    final value = wave(phase, 0.05, 0.012, 0.12 * amplitudeMv) +
        wave(phase, 0.2, 0.018, amplitudeMv) +
        wave(phase, 0.4, 0.04, 0.3 * amplitudeMv) +
        (noiseMv == 0 ? 0 : (random.nextDouble() - 0.5) * 2 * noiseMv);
    samples.add(value);
    times.add(time);
  }

  return SyntheticEcg(samplesMv: samples, timesSeconds: times);
}
