import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_timestamps.dart';

void main() {
  test('duplicate flush timestamps get one sample step', () {
    final repair = repairEcgReportTimestamps(
      timesSeconds: const [0, 0, 0, 0.1, 0.1],
      sampleRateHz: 500,
    );

    expect(repair.repairedSamples, 3);
    expect(repair.timesSeconds[0], 0);
    expect(repair.timesSeconds[1], closeTo(0.002, 1e-9));
    expect(repair.timesSeconds[2], closeTo(0.004, 1e-9));
    expect(repair.timesSeconds[3], closeTo(0.1, 1e-9));
    expect(repair.timesSeconds[4], closeTo(0.102, 1e-9));
  });

  test('a real gap is preserved', () {
    final repair = repairEcgReportTimestamps(
      timesSeconds: const [0, 0.002, 0.5],
      sampleRateHz: 500,
    );

    expect(repair.repairedSamples, 0);
    expect(repair.timesSeconds, [0, 0.002, 0.5]);
  });

  test('backwards timestamps move forward by one step', () {
    final repair = repairEcgReportTimestamps(
      timesSeconds: const [0, 0.1, 0.05],
      sampleRateHz: 500,
    );

    expect(repair.repairedSamples, 1);
    expect(repair.timesSeconds[2], closeTo(0.102, 1e-9));
  });

  test('non-finite timestamps are rebuilt', () {
    final repair = repairEcgReportTimestamps(
      timesSeconds: const [0, double.nan, 0.004],
      sampleRateHz: 500,
    );

    expect(repair.repairedSamples, 1);
    expect(repair.timesSeconds[1], closeTo(0.002, 1e-9));
    expect(repair.timesSeconds[2], closeTo(0.004, 1e-9));
  });

  test('250 Hz uses a 4 ms step', () {
    final repair = repairEcgReportTimestamps(
      timesSeconds: const [0, 0],
      sampleRateHz: 250,
    );

    expect(repair.timesSeconds[1], closeTo(0.004, 1e-9));
  });

  test('empty input stays empty', () {
    final repair = repairEcgReportTimestamps(
      timesSeconds: const [],
      sampleRateHz: 500,
    );

    expect(repair.timesSeconds, isEmpty);
    expect(repair.repairedSamples, 0);
  });

  test('invalid sample rate is rejected', () {
    expect(
      () => repairEcgReportTimestamps(timesSeconds: const [0], sampleRateHz: 0),
      throwsArgumentError,
    );
  });
}
