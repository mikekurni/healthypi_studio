import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_baseline.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';

void main() {
  test('median of an odd sample count is the middle value', () {
    expect(medianEcgBaselineMv([3, 1, 2]), 2);
  });

  test('median of an even sample count averages the middle two', () {
    expect(medianEcgBaselineMv([1, 2, 3, 4]), 2.5);
  });

  test('median ignores NaN and infinity', () {
    expect(
      medianEcgBaselineMv([1, double.nan, 3, double.infinity, 2]),
      2,
    );
  });

  test('median of no finite samples is zero', () {
    expect(medianEcgBaselineMv([]), 0);
    expect(medianEcgBaselineMv([double.nan]), 0);
  });

  test('cell baseline only uses samples inside the half-open window', () {
    final baseline = ecgReportCellBaselineMv(
      samplesMv: const [0, 1, 2, 3, 4],
      timesSeconds: const [0, 0.01, 0.02, 0.03, 0.04],
      startSeconds: 0.01,
      endSeconds: 0.03,
    );

    expect(baseline, 1.5);
  });

  test('cell baseline ignores non-finite samples', () {
    final baseline = ecgReportCellBaselineMv(
      samplesMv: const [0, double.nan, 2, 4],
      timesSeconds: const [0, 0.01, 0.02, 0.03],
      startSeconds: 0,
      endSeconds: 1,
    );

    expect(baseline, 2);
  });

  test('baseline point puts the median at the cell centre', () {
    final baselinePt = ecgReportBaselinePt(
      cellCenterPt: 100,
      baselineMv: 0.5,
      gainMmPerMv: 10,
    );

    expect(baselinePt, closeTo(114.17325, 1e-6));
    final medianY = baselinePt - ecgReportMvToPt(0.5, 10);
    expect(medianY, closeTo(100, 1e-6));
  });
}
