import 'dart:math' as math;

import 'ecg_report_baseline.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_series.dart';

/// Measurements that can be computed reliably from the recorded waveform.
///
/// PR, QRS, QT/QTc, and axis are deliberately absent until a validated
/// delineator exists.
class EcgReportMeasurements {
  const EcgReportMeasurements({this.heartRateBpm});

  final int? heartRateBpm;

  bool get hasHeartRate => heartRateBpm != null;
}

/// Estimates heart rate from R peaks on the best available limb lead.
///
/// This is deliberately conservative: it returns null when there are too few
/// beats, the rate is outside 30-220 bpm, or the R-R intervals are too
/// irregular. A blank field is better than a made-up measurement.
EcgReportMeasurements measureEcgReport(EcgReportSeries series) {
  final lead = _bestLead(series);
  if (lead == null) return const EcgReportMeasurements();

  final count = math.min(lead.samplesMv.length, series.timesSeconds.length);
  final values = <double>[];
  final times = <double>[];
  for (var i = 0; i < count; i++) {
    final value = lead.samplesMv[i];
    final time = series.timesSeconds[i];
    if (value.isFinite && time.isFinite) {
      values.add(value);
      times.add(time);
    }
  }
  if (values.length < 3) return const EcgReportMeasurements();

  final sampleRate = _medianSampleRate(times);
  if (sampleRate < 50) return const EcgReportMeasurements();

  final baseline = medianEcgBaselineMv(values);
  final centered = [for (final value in values) value - baseline];

  final derivative = List<double>.filled(centered.length, 0);
  for (var i = 1; i < centered.length; i++) {
    derivative[i] = centered[i] - centered[i - 1];
  }
  final squared = [for (final d in derivative) d * d];

  final integration = math.max(1, (0.08 * sampleRate).round());
  final integrated = List<double>.filled(squared.length, 0);
  var running = 0.0;
  for (var i = 0; i < squared.length; i++) {
    running += squared[i];
    if (i >= integration) running -= squared[i - integration];
    integrated[i] = running / integration;
  }

  final maximum = integrated.reduce(math.max);
  final mean = integrated.reduce((a, b) => a + b) / integrated.length;
  if (maximum <= mean) return const EcgReportMeasurements();
  final threshold = mean + (maximum - mean) * 0.25;

  final refractory = (0.2 * sampleRate).round();
  final candidates = <int>[];
  for (var i = 1; i < integrated.length - 1; i++) {
    if (integrated[i] < threshold) continue;
    if (integrated[i] < integrated[i - 1] || integrated[i] <= integrated[i + 1]) {
      continue;
    }
    if (candidates.isEmpty || i - candidates.last >= refractory) {
      candidates.add(i);
    } else if (integrated[i] > integrated[candidates.last]) {
      candidates[candidates.length - 1] = i;
    }
  }

  final search = math.max(1, (0.06 * sampleRate).round());
  final peaks = <double>[];
  for (final candidate in candidates) {
    var bestIndex = candidate;
    var bestValue = centered[candidate].abs();
    final start = math.max(0, candidate - search);
    final end = math.min(centered.length - 1, candidate + search);
    for (var i = start; i <= end; i++) {
      final value = centered[i].abs();
      if (value > bestValue) {
        bestValue = value;
        bestIndex = i;
      }
    }
    final peakTime = times[bestIndex];
    if (peaks.isEmpty || peakTime - peaks.last >= 0.2) {
      peaks.add(peakTime);
    }
  }

  if (peaks.length < 4) return const EcgReportMeasurements();

  final intervals = <double>[];
  for (var i = 1; i < peaks.length; i++) {
    final rr = peaks[i] - peaks[i - 1];
    if (rr > 0) intervals.add(rr);
  }
  if (intervals.length < 3) return const EcgReportMeasurements();

  intervals.sort();
  final medianRr = intervals[intervals.length ~/ 2];
  if (medianRr <= 0) return const EcgReportMeasurements();

  final heartRate = (60 / medianRr).round();
  if (heartRate < 30 || heartRate > 220) {
    return const EcgReportMeasurements();
  }

  final meanRr = intervals.reduce((a, b) => a + b) / intervals.length;
  var variance = 0.0;
  for (final rr in intervals) {
    final delta = rr - meanRr;
    variance += delta * delta;
  }
  variance /= intervals.length;
  final coefficient = medianRr == 0 ? 0.0 : math.sqrt(variance) / meanRr;
  if (coefficient > 0.30) return const EcgReportMeasurements();

  return EcgReportMeasurements(heartRateBpm: heartRate);
}

EcgReportLeadSeries? _bestLead(EcgReportSeries series) {
  for (final lead in [EcgLead.ii, EcgLead.i, EcgLead.v1]) {
    final candidate = series.lead(lead);
    if (candidate.available && candidate.samplesMv.isNotEmpty) {
      return candidate;
    }
  }
  return null;
}

double _medianSampleRate(List<double> times) {
  final deltas = <double>[];
  for (var i = 1; i < times.length; i++) {
    final delta = times[i] - times[i - 1];
    if (delta > 0 && delta.isFinite) deltas.add(delta);
  }
  if (deltas.isEmpty) return 0;
  deltas.sort();
  return 1 / deltas[deltas.length ~/ 2];
}
