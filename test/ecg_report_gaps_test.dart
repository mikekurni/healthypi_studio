import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_gaps.dart';

void main() {
  test('regular samples have no gaps', () {
    final scan = detectEcgReportGaps([0, 0.002, 0.004, 0.006]);

    expect(scan.hasGaps, isFalse);
    expect(scan.medianIntervalSeconds, closeTo(0.002, 1e-12));
    expect(scan.thresholdSeconds, closeTo(0.004, 1e-12));
  });

  test('100 ms gap is found with its indices and missing time', () {
    final scan = detectEcgReportGaps([0, 0.002, 0.004, 0.106, 0.108]);

    expect(scan.hasGaps, isTrue);
    final gap = scan.gaps.single;
    expect(gap.startIndex, 2);
    expect(gap.endIndex, 3);
    expect(gap.durationSeconds, closeTo(0.102, 1e-12));
    expect(gap.missingSeconds, closeTo(0.1, 1e-12));
    expect(scan.totalMissingSeconds, closeTo(0.1, 1e-12));
  });

  test('multiple gaps are reported separately', () {
    final times = [for (var i = 0; i < 20; i++) i * 0.002];
    for (var i = 5; i < times.length; i++) {
      times[i] += 0.1;
    }
    for (var i = 11; i < times.length; i++) {
      times[i] += 0.1;
    }

    final scan = detectEcgReportGaps(times);

    expect(scan.gaps.length, 2);
    expect(scan.totalMissingSeconds, closeTo(0.2, 1e-9));
  });

  test('a single sample has no gaps', () {
    final scan = detectEcgReportGaps([0]);

    expect(scan.hasGaps, isFalse);
    expect(scan.medianIntervalSeconds, 0);
  });

  test('an empty series has no gaps', () {
    final scan = detectEcgReportGaps([]);

    expect(scan.hasGaps, isFalse);
    expect(scan.gaps, isEmpty);
  });
}
