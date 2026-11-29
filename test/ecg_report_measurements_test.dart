import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_measurements.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';

import 'support/ecg_report_fixtures.dart';

void main() {
  final channels = [
    ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
  ];

  EcgReportSeries seriesFrom(SyntheticEcg wave) {
    final zeros = List<double>.filled(wave.samplesMv.length, 0);
    return buildEcgReportSeries(EcgReportWindow(
      metadata: RecordingMetadata(deviceId: 'test', channels: channels),
      channels: channels,
      timesSeconds: wave.timesSeconds,
      samplesByChannel: {
        'ecg1': zeros,
        'ecg2': wave.samplesMv,
        'ecg3': zeros,
      },
    ));
  }

  test('detects a 60 bpm rhythm', () {
    final measurements = measureEcgReport(seriesFrom(syntheticEcg(bpm: 60)));
    expect(measurements.heartRateBpm, closeTo(60, 2));
  });

  test('detects a 90 bpm rhythm', () {
    final measurements = measureEcgReport(seriesFrom(syntheticEcg(bpm: 90)));
    expect(measurements.heartRateBpm, closeTo(90, 2));
  });

  test('tolerates a little noise', () {
    final measurements = measureEcgReport(
      seriesFrom(syntheticEcg(bpm: 72, noiseMv: 0.02)),
    );
    expect(measurements.heartRateBpm, closeTo(72, 3));
  });

  test('a flat trace has no heart rate', () {
    final measurements = measureEcgReport(
      seriesFrom(SyntheticEcg(
        samplesMv: List<double>.filled(2500, 0),
        timesSeconds: [for (var i = 0; i < 2500; i++) i / 500],
      )),
    );
    expect(measurements.heartRateBpm, isNull);
  });

  test('too short a window has no heart rate', () {
    final measurements = measureEcgReport(seriesFrom(syntheticEcg(seconds: 1)));
    expect(measurements.heartRateBpm, isNull);
  });
}
