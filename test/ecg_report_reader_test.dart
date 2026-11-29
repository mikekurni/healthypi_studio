import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/biosignal_file_writer.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('hpi_ecg_report_reader');
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  List<ChannelInfo> channels() => [
        ChannelInfo(
          id: 'ecg1',
          name: 'ECG I',
          unit: 'mV',
          samplingRate: 500,
        ),
        ChannelInfo(
          id: 'ecg2',
          name: 'ECG II',
          unit: 'mV',
          samplingRate: 500,
        ),
      ];

  Future<File> write(
    List<MultiChannelSample> samples, {
    List<ChannelInfo>? channelList,
  }) async {
    final file = File(
      '${tmp.path}/recording_${DateTime.now().microsecondsSinceEpoch}.hpd',
    );
    final writer = BiosignalFileWriter(file);
    await writer.writeHeader(RecordingMetadata(
      deviceId: 'HealthyPi 6',
      channels: channelList ?? channels(),
      recordingDuration: const Duration(seconds: 12),
      totalSamples: samples.length,
    ));
    if (samples.isNotEmpty) await writer.writeSamples(samples);
    await writer.finalize();
    return file;
  }

  MultiChannelSample sample(
    int sequence,
    int timestampMicros,
    Map<String, double> values,
  ) =>
      MultiChannelSample(
        sequenceNumber: sequence,
        timestampMicros: timestampMicros,
        values: values,
      );

  test('stops at the time window, not at a sample count', () async {
    final file = await write([
      sample(0, 0, {'ecg1': 0.1, 'ecg2': 0.2}),
      sample(1, 5 * Duration.microsecondsPerSecond, {'ecg1': 0.3, 'ecg2': 0.4}),
      sample(2, 11 * Duration.microsecondsPerSecond, {'ecg1': 0.5, 'ecg2': 0.6}),
    ]);

    final window = await readEcgReportWindow(file: file);

    expect(window.sampleCount, 2);
    expect(window.timesSeconds, [0, 5]);
    expect(window.windowSeconds, 5);
    expect(window.samplesByChannel['ecg1'], [0.1, 0.3]);
    expect(window.samplesByChannel['ecg2'], [0.2, 0.4]);
  });

  test('timestamps are relative to the first sample', () async {
    final start = 1000000;
    final file = await write([
      sample(0, start, {'ecg1': 0.1, 'ecg2': 0.2}),
      sample(1, start + 2000, {'ecg1': 0.3, 'ecg2': 0.4}),
    ]);

    final window = await readEcgReportWindow(file: file);

    expect(window.timesSeconds[0], 0);
    expect(window.timesSeconds[1], closeTo(0.002, 1e-9));
  });

  test('missing channel values become NaN', () async {
    final file = await write([
      sample(0, 0, {'ecg1': 0.5}),
    ]);

    final window = await readEcgReportWindow(file: file);

    expect(window.samplesByChannel['ecg1'], [0.5]);
    expect(window.samplesByChannel['ecg2']!.single.isNaN, isTrue);
  });

  test('maxSeconds excludes the boundary sample', () async {
    final file = await write([
      sample(0, 0, {'ecg1': 0, 'ecg2': 0}),
      sample(1, 500000, {'ecg1': 0, 'ecg2': 0}),
      sample(2, 1000000, {'ecg1': 0, 'ecg2': 0}),
    ]);

    final window = await readEcgReportWindow(file: file, maxSeconds: 1);

    expect(window.timesSeconds, [0, 0.5]);
  });

  test('empty recording returns an empty window', () async {
    final file = await write([]);

    final window = await readEcgReportWindow(file: file);

    expect(window.isEmpty, isTrue);
    expect(window.timesSeconds, isEmpty);
    expect(window.samplesByChannel['ecg1'], isEmpty);
    expect(window.metadata.deviceId, 'HealthyPi 6');
  });

  test('batched timestamps are repaired on read', () async {
    final file = await write([
      sample(0, 0, {'ecg1': 0, 'ecg2': 0}),
      sample(1, 0, {'ecg1': 0, 'ecg2': 0}),
      sample(2, 0, {'ecg1': 0, 'ecg2': 0}),
      sample(3, 100000, {'ecg1': 0, 'ecg2': 0}),
      sample(4, 100000, {'ecg1': 0, 'ecg2': 0}),
    ]);

    final window = await readEcgReportWindow(file: file);

    expect(window.repairedTimestampCount, greaterThan(0));
    expect(window.timesSeconds[1], closeTo(0.002, 1e-9));
    expect(window.timesSeconds[2], closeTo(0.004, 1e-9));
    expect(window.timesSeconds[3], closeTo(0.1, 1e-9));
    expect(window.timesSeconds[4], closeTo(0.102, 1e-9));
    for (var i = 1; i < window.timesSeconds.length; i++) {
      expect(window.timesSeconds[i], greaterThan(window.timesSeconds[i - 1]));
    }
  });
}
