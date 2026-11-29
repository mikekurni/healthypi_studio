import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_trace.dart';

import 'support/ecg_report_fixtures.dart';

void main() {
  test('1 mV peak-to-peak renders 10 mm at 10 mm/mV', () {
    final wave = squareWave(peakToPeakMv: 1);
    final trace = buildEcgReportTrace(
      samplesMv: wave.samplesMv,
      timesSeconds: wave.timesSeconds,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 0,
      topPt: 200,
    );

    final ys = trace.segments.expand((segment) => segment).map((p) => p.yPt);
    final heightPt = ys.reduce(math.max) - ys.reduce(math.min);

    expect(heightPt, closeTo(28.3465, 1e-6));
    expect(heightPt / kEcgReportMmToPt, closeTo(10, 1e-6));
    expect(trace.clipped, isFalse);
  });

  test('1 second renders 25 mm at 25 mm/s', () {
    final trace = buildEcgReportTrace(
      samplesMv: const [0, 0],
      timesSeconds: const [0, 1],
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 0,
      topPt: 200,
    );

    final points = trace.segments.single;
    final widthPt = points.last.xPt - points.first.xPt;

    expect(widthPt, closeTo(70.86625, 1e-6));
    expect(widthPt / kEcgReportMmToPt, closeTo(25, 1e-6));
  });

  test('positive voltage moves up in PDF coordinates', () {
    final trace = buildEcgReportTrace(
      samplesMv: const [0, 0.5],
      timesSeconds: const [0, 0.002],
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 0,
      topPt: 200,
    );

    final points = trace.segments.single;
    expect(points.last.yPt, greaterThan(points.first.yPt));
    expect(points.last.yPt - points.first.yPt, closeTo(14.17325, 1e-6));
  });

  test('cell trace uses only the window and starts at x zero', () {
    final trace = buildEcgReportCellTrace(
      samplesMv: const [1, 2, 3, 4],
      timesSeconds: const [0, 0.1, 0.2, 0.3],
      startSeconds: 0.1,
      endSeconds: 0.3,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 0,
      topPt: 200,
    );

    final points = trace.segments.single;
    expect(points.length, 2);
    expect(points.first.xPt, 0);
    expect(points.last.xPt, closeTo(ecgReportSecondsToPt(0.1, 25), 1e-9));
  });

  test('calibration pulse is 1 mV tall and 200 ms wide', () {
    final widthPt = ecgReportCalibrationWidthPt(25);
    final heightPt = ecgReportCalibrationHeightPt(10);

    expect(widthPt, closeTo(14.17325, 1e-6));
    expect(widthPt / kEcgReportMmToPt, closeTo(5, 1e-6));
    expect(heightPt, closeTo(28.3465, 1e-6));
    expect(heightPt / kEcgReportMmToPt, closeTo(10, 1e-6));
  });

  test('3 mV signal clamps inside the cell', () {
    final wave = constantWave(mv: 3, seconds: 0.1);
    final trace = buildEcgReportTrace(
      samplesMv: wave.samplesMv,
      timesSeconds: wave.timesSeconds,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 40,
      topPt: 160,
    );

    expect(trace.clipped, isTrue);
    for (final point in trace.segments.expand((segment) => segment)) {
      expect(point.yPt, inInclusiveRange(40, 160));
    }
  });

  test('100 ms gap starts a new segment without compressing time', () {
    final base = constantWave(mv: 0, seconds: 1, sampleRate: 500);
    final gapped = withGap(source: base, atSample: 250, gapSeconds: 0.1);

    final trace = buildEcgReportTrace(
      samplesMv: gapped.samplesMv,
      timesSeconds: gapped.timesSeconds,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 0,
      topPt: 200,
    );

    expect(trace.segments.length, 2);
    final before = trace.segments.first.last;
    final after = trace.segments.last.first;
    final gapPt = after.xPt - before.xPt;

    expect(gapPt, closeTo(ecgReportSecondsToPt(0.102, 25), 1e-6));
    expect(gapPt, greaterThan(ecgReportSecondsToPt(0.1, 25)));
  });

  test('continuous series stays in one segment', () {
    final wave = constantWave(mv: 0, seconds: 1, sampleRate: 500);
    final trace = buildEcgReportTrace(
      samplesMv: wave.samplesMv,
      timesSeconds: wave.timesSeconds,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      baselinePt: 100,
      bottomPt: 0,
      topPt: 200,
    );

    expect(trace.segments.length, 1);
  });

  test('missing lead has no channel and renders a flat baseline', () {
    expect(EcgLead.v2.isAvailable, isFalse);
    expect(EcgLead.v2.channelId, isNull);

    final flat = flatEcgReportTrace(widthPt: 100, baselinePt: 50);

    expect(flat.segments.length, 1);
    expect(flat.segments.single.length, 2);
    expect(flat.segments.single.every((point) => point.yPt == 50), isTrue);
    expect(flat.segments.single.first.xPt, 0);
    expect(flat.segments.single.last.xPt, 100);
  });
}
