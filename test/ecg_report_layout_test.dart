import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';

void main() {
  test('A4 landscape geometry leaves room for four 2.5 s columns', () {
    expect(kEcgReportColumnWidthPt, closeTo(177.165625, 1e-6));
    expect(kEcgReportGridWidthPt, closeTo(708.6625, 1e-6));
    expect(
      kEcgReportPageWidthPt - 2 * kEcgReportHorizontalMarginPt,
      closeTo(kEcgReportGridWidthPt, 1e-6),
    );
    expect(
      kEcgReportTopMarginPt +
          kEcgReportHeaderHeightPt +
          kEcgReportGridHeightPt +
          kEcgReportFooterHeightPt +
          kEcgReportBottomMarginPt,
      closeTo(kEcgReportPageHeightPt, 1e-6),
    );
  });

  test('25 mm/s shows 2.5 s per column and 10 s per page', () {
    expect(ecgReportSecondsPerColumn(25), closeTo(2.5, 1e-9));
    expect(ecgReportPageSeconds(25), closeTo(10, 1e-9));
  });

  test('50 mm/s shows 1.25 s per column and 5 s per page', () {
    expect(ecgReportSecondsPerColumn(50), closeTo(1.25, 1e-9));
    expect(ecgReportPageSeconds(50), closeTo(5, 1e-9));
  });

  test('1 mV at 10 mm/mV is 10 mm and 28.3465 pt', () {
    expect(
      kEcgReportCalibrationMv * kEcgReportStandardGainMmPerMv,
      closeTo(10, 1e-9),
    );
    expect(
      kEcgReportCalibrationMv *
          kEcgReportStandardGainMmPerMv *
          kEcgReportMmToPt,
      closeTo(28.3465, 1e-6),
    );
  });

  test('calibration pulse is 5 mm wide at 25 mm/s', () {
    expect(
      kEcgReportCalibrationSeconds * kEcgReportStandardSpeedMmPerSec,
      closeTo(5, 1e-9),
    );
  });

  test('3x4 rows cover all twelve leads once', () {
    final leads = kEcgReport3x4Rows.expand((row) => row).toList();
    expect(leads.length, 12);
    expect(leads.toSet().length, 12);
    expect(leads.where((lead) => lead == EcgLead.v1).length, 1);
  });

  test('available, computed, and missing leads are explicit', () {
    final recorded = EcgLead.values
        .where((lead) => lead.source == EcgLeadSource.recorded)
        .toList();
    final computed = EcgLead.values
        .where((lead) => lead.source == EcgLeadSource.computed)
        .toList();
    final missing = EcgLead.values
        .where((lead) => lead.source == EcgLeadSource.missing)
        .toList();

    expect(recorded, [EcgLead.i, EcgLead.ii, EcgLead.v1]);
    expect(computed, [EcgLead.iii, EcgLead.avr, EcgLead.avl, EcgLead.avf]);
    expect(missing, [EcgLead.v2, EcgLead.v3, EcgLead.v4, EcgLead.v5, EcgLead.v6]);
  });

  test('6x1 pages cover limb and chest leads', () {
    expect(kEcgReportLimbLeads, [
      EcgLead.i,
      EcgLead.ii,
      EcgLead.iii,
      EcgLead.avr,
      EcgLead.avl,
      EcgLead.avf,
    ]);
    expect(kEcgReportChestLeads, [
      EcgLead.v1,
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ]);
  });
}
