import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';

void main() {
  final channels = [
    ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
  ];

  EcgReportWindow window({
    Map<String, List<double>>? samplesByChannel,
    List<double>? timesSeconds,
  }) =>
      EcgReportWindow(
        metadata: RecordingMetadata(
          deviceId: 'HealthyPi 6',
          channels: channels,
        ),
        channels: channels,
        timesSeconds: timesSeconds ?? const [0, 0.002, 0.004],
        samplesByChannel: samplesByChannel ??
            {
              'ecg1': [1, 2, 3],
              'ecg2': [4, 5, 6],
              'ecg3': [0.1, 0.2, 0.3],
            },
      );

  test('recorded leads keep their samples', () {
    final series = buildEcgReportSeries(window());

    expect(series.lead(EcgLead.i).available, isTrue);
    expect(series.lead(EcgLead.i).samplesMv, [1, 2, 3]);
    expect(series.lead(EcgLead.ii).samplesMv, [4, 5, 6]);
    expect(series.lead(EcgLead.v1).samplesMv, [0.1, 0.2, 0.3]);
  });

  test('limb leads follow Einthoven and Goldberger', () {
    final series = buildEcgReportSeries(window());

    expect(series.lead(EcgLead.iii).samplesMv, [3, 3, 3]);
    expect(series.lead(EcgLead.avr).samplesMv, [-2.5, -3.5, -4.5]);
    expect(series.lead(EcgLead.avl).samplesMv, [-1, -0.5, 0]);
    expect(series.lead(EcgLead.avf).samplesMv, [3.5, 4, 4.5]);
  });

  test('missing leads are unavailable with empty samples', () {
    final series = buildEcgReportSeries(window());

    for (final lead in [
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ]) {
      expect(series.lead(lead).available, isFalse);
      expect(series.lead(lead).samplesMv, isEmpty);
    }
    expect(series.missingLeads, containsAll([EcgLead.v2, EcgLead.v3]));
    expect(series.missingLeads, isNot(contains(EcgLead.iii)));
  });

  test('NaN input stays NaN in computed leads', () {
    final series = buildEcgReportSeries(window(
      samplesByChannel: {
        'ecg1': [1, double.nan, 3],
        'ecg2': [4, 5, 6],
        'ecg3': [0.1, 0.2, 0.3],
      },
    ));

    expect(series.lead(EcgLead.iii).available, isTrue);
    expect(series.lead(EcgLead.iii).samplesMv[0], 3);
    expect(series.lead(EcgLead.iii).samplesMv[1].isNaN, isTrue);
    expect(series.lead(EcgLead.iii).samplesMv[2], 3);
    expect(series.lead(EcgLead.avr).samplesMv[1].isNaN, isTrue);
  });

  test('computed leads need both limb leads', () {
    final series = buildEcgReportSeries(window(
      samplesByChannel: {
        'ecg3': [0.1, 0.2, 0.3],
      },
    ));

    expect(series.lead(EcgLead.v1).available, isTrue);
    for (final lead in [
      EcgLead.i,
      EcgLead.ii,
      EcgLead.iii,
      EcgLead.avr,
      EcgLead.avl,
      EcgLead.avf,
    ]) {
      expect(series.lead(lead).available, isFalse);
      expect(series.lead(lead).samplesMv, isEmpty);
    }
  });

  test('all-NaN leads are unavailable', () {
    final series = buildEcgReportSeries(window(
      samplesByChannel: {
        'ecg1': [double.nan, double.nan, double.nan],
        'ecg2': [double.nan, double.nan, double.nan],
        'ecg3': [double.nan, double.nan, double.nan],
      },
    ));

    expect(series.lead(EcgLead.i).available, isFalse);
    expect(series.lead(EcgLead.ii).available, isFalse);
    expect(series.lead(EcgLead.v1).available, isFalse);
    expect(series.lead(EcgLead.iii).available, isFalse);
  });

  test('short channel lists pad with NaN to keep time alignment', () {
    final series = buildEcgReportSeries(window(
      samplesByChannel: {
        'ecg1': [1, 2],
        'ecg2': [4, 5, 6],
        'ecg3': [0.1, 0.2, 0.3],
      },
    ));

    expect(series.lead(EcgLead.i).samplesMv.length, 3);
    expect(series.lead(EcgLead.i).samplesMv[2].isNaN, isTrue);
    expect(series.lead(EcgLead.iii).samplesMv[0], 3);
    expect(series.lead(EcgLead.iii).samplesMv[1], 3);
    expect(series.lead(EcgLead.iii).samplesMv[2].isNaN, isTrue);
  });

  test('series exposes detected gaps', () {
    final series = buildEcgReportSeries(window(
      timesSeconds: const [0, 0.002, 0.004, 0.106, 0.108],
      samplesByChannel: {
        'ecg1': [1, 2, 3, 4, 5],
        'ecg2': [1, 2, 3, 4, 5],
        'ecg3': [0.1, 0.2, 0.3, 0.4, 0.5],
      },
    ));

    expect(series.gapScan.hasGaps, isTrue);
    expect(series.gapScan.gaps.single.missingSeconds, closeTo(0.1, 1e-12));
  });

  test('series computes a per-cell median baseline', () {
    final series = buildEcgReportSeries(window(
      timesSeconds: const [0, 0.002, 0.004, 0.006],
      samplesByChannel: {
        'ecg1': [1, 1, 1, 100],
        'ecg2': [0, 0, 0, 0],
        'ecg3': [0, 0, 0, 0],
      },
    ));

    expect(
      series.baselineMv(EcgLead.i, startSeconds: 0, endSeconds: 0.008),
      1,
    );
    expect(
      series.baselineMv(EcgLead.i, startSeconds: 0.004, endSeconds: 0.008),
      50.5,
    );
  });
}
