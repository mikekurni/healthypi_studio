import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_filtering.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/filter_chain_controller.dart';

void main() {
  final channels = [
    ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
  ];

  EcgReportSeries seriesFor(List<double> signal) {
    final times = [for (var i = 0; i < signal.length; i++) i / 500];
    final zeros = List<double>.filled(signal.length, 0);
    return buildEcgReportSeries(EcgReportWindow(
      metadata: RecordingMetadata(deviceId: 'test', channels: channels),
      channels: channels,
      timesSeconds: times,
      samplesByChannel: {
        'ecg1': zeros,
        'ecg2': signal,
        'ecg3': zeros,
      },
    ));
  }

  double range(List<double> values) =>
      values.reduce(math.max) - values.reduce(math.min);

  test('0.5-40 Hz keeps a 1 Hz signal', () {
    final signal = [
      for (var i = 0; i < 5000; i++) math.sin(2 * math.pi * 1 * i / 500),
    ];
    final spec = FilterChainController().ecgForMains(50);
    final filtered = applyEcgReportFilter(
      seriesFor(signal),
      designs: spec.designsFor(500),
    );

    expect(range(filtered.lead(EcgLead.ii).samplesMv), greaterThan(1.5));
  });

  test('0.5-40 Hz removes a 60 Hz signal', () {
    final signal = [
      for (var i = 0; i < 5000; i++) math.sin(2 * math.pi * 60 * i / 500),
    ];
    final spec = FilterChainController().ecgForMains(50);
    final filtered = applyEcgReportFilter(
      seriesFor(signal),
      designs: spec.designsFor(500),
    );

    expect(range(filtered.lead(EcgLead.ii).samplesMv), lessThan(0.5));
  });
}
