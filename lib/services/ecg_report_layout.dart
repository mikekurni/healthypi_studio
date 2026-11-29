/// Geometry and lead map for the clinical ECG report PDF.
///
/// One source of truth for page size, millimetre conversion, grid spacing,
/// calibration pulse, and the 3x4 / 6x1 lead order.
library;

/// One millimetre in PDF points (72 points per inch).
const double kEcgReportMmToPt = 2.83465;

/// A4 landscape in points.
const double kEcgReportPageWidthPt = 841.89;
const double kEcgReportPageHeightPt = 595.28;

const double kEcgReportTopMarginPt = 20;
const double kEcgReportBottomMarginPt = 20;
const double kEcgReportHeaderHeightPt = 90;
const double kEcgReportFooterHeightPt = 22;

/// Standard clinical paper speed and gain.
const double kEcgReportStandardSpeedMmPerSec = 25;
const double kEcgReportStandardGainMmPerMv = 10;

/// Time shown in one 3x4 column at the standard 25 mm/s.
const double kEcgReportColumnSeconds = 2.5;

/// Four columns across the 3x4 page.
const int kEcgReportColumnCount = 4;

/// Three lead rows plus the lead II rhythm strip.
const int kEcgReport3x4RowCount = 4;

/// Six rows on each 6x1 page.
const int kEcgReport6x1RowCount = 6;

/// Grid squares.
const double kEcgReportLargeSquareMm = 5;
const double kEcgReportSmallSquareMm = 1;

/// Calibration pulse: 1 mV tall, 200 ms wide.
const double kEcgReportCalibrationMv = 1;
const double kEcgReportCalibrationSeconds = 0.2;

/// Stroke widths for the PDF renderer.
const double kEcgReportTraceLineWidthPt = 0.8;
const double kEcgReportGridLineWidthPt = 0.5;
const double kEcgReportGridDotRadiusPt = 0.15;

/// One column is 2.5 s at 25 mm/s, so the width is fixed by the paper speed.
const double kEcgReportColumnWidthPt =
    kEcgReportColumnSeconds * kEcgReportStandardSpeedMmPerSec * kEcgReportMmToPt;

const double kEcgReportGridWidthPt =
    kEcgReportColumnCount * kEcgReportColumnWidthPt;

const double kEcgReportHorizontalMarginPt =
    (kEcgReportPageWidthPt - kEcgReportGridWidthPt) / 2;

const double kEcgReportGridHeightPt = kEcgReportPageHeightPt -
    kEcgReportTopMarginPt -
    kEcgReportBottomMarginPt -
    kEcgReportHeaderHeightPt -
    kEcgReportFooterHeightPt;

const double kEcgReport3x4RowHeightPt =
    kEcgReportGridHeightPt / kEcgReport3x4RowCount;

const double kEcgReport6x1RowHeightPt =
    kEcgReportGridHeightPt / kEcgReport6x1RowCount;

/// Time shown in one column at [speedMmPerSec].
///
/// At 25 mm/s this is 2.5 s. At 50 mm/s it is 1.25 s, so a 10 s recording
/// needs two pages.
double ecgReportSecondsPerColumn(double speedMmPerSec) {
  assert(speedMmPerSec > 0);
  return kEcgReportColumnWidthPt / (speedMmPerSec * kEcgReportMmToPt);
}

/// Time shown across all four columns at [speedMmPerSec].
double ecgReportPageSeconds(double speedMmPerSec) =>
    ecgReportSecondsPerColumn(speedMmPerSec) * kEcgReportColumnCount;

/// Horizontal distance in PDF points for [seconds] at [speedMmPerSec].
double ecgReportSecondsToPt(double seconds, double speedMmPerSec) =>
    seconds * speedMmPerSec * kEcgReportMmToPt;

/// Vertical distance in PDF points for [mv] at [gainMmPerMv].
double ecgReportMvToPt(double mv, double gainMmPerMv) =>
    mv * gainMmPerMv * kEcgReportMmToPt;

/// Calibration pulse width in PDF points.
double ecgReportCalibrationWidthPt(double speedMmPerSec) =>
    ecgReportSecondsToPt(kEcgReportCalibrationSeconds, speedMmPerSec);

/// Calibration pulse height in PDF points.
double ecgReportCalibrationHeightPt(double gainMmPerMv) =>
    ecgReportMvToPt(kEcgReportCalibrationMv, gainMmPerMv);

/// Where a lead's samples come from.
enum EcgLeadSource {
  /// Stored in the recording.
  recorded,

  /// Derived from lead I and lead II.
  computed,

  /// Not recorded by this device.
  missing,
}

/// The twelve standard leads, in display order.
enum EcgLead {
  i('I', 'ecg1', EcgLeadSource.recorded),
  ii('II', 'ecg2', EcgLeadSource.recorded),
  iii('III', 'lead_iii', EcgLeadSource.computed),
  avr('aVR', 'avr', EcgLeadSource.computed),
  avl('aVL', 'avl', EcgLeadSource.computed),
  avf('aVF', 'avf', EcgLeadSource.computed),
  v1('V1', 'ecg3', EcgLeadSource.recorded),
  v2('V2', null, EcgLeadSource.missing),
  v3('V3', null, EcgLeadSource.missing),
  v4('V4', null, EcgLeadSource.missing),
  v5('V5', null, EcgLeadSource.missing),
  v6('V6', null, EcgLeadSource.missing);

  const EcgLead(this.label, this.channelId, this.source);

  /// Short label printed beside the trace.
  final String label;

  /// Recording channel, or null when the lead is not recorded.
  final String? channelId;

  final EcgLeadSource source;

  bool get isAvailable => source != EcgLeadSource.missing;
}

/// 3x4 lead order: four columns, three lead rows.
const List<List<EcgLead>> kEcgReport3x4Rows = [
  [EcgLead.i, EcgLead.avr, EcgLead.v1, EcgLead.v4],
  [EcgLead.ii, EcgLead.avl, EcgLead.v2, EcgLead.v5],
  [EcgLead.iii, EcgLead.avf, EcgLead.v3, EcgLead.v6],
];

/// Full-width rhythm strip below the 3x4 rows.
const EcgLead kEcgReportRhythmLead = EcgLead.ii;

/// 6x1 limb-lead page order.
const List<EcgLead> kEcgReportLimbLeads = [
  EcgLead.i,
  EcgLead.ii,
  EcgLead.iii,
  EcgLead.avr,
  EcgLead.avl,
  EcgLead.avf,
];

/// 6x1 chest-lead page order.
const List<EcgLead> kEcgReportChestLeads = [
  EcgLead.v1,
  EcgLead.v2,
  EcgLead.v3,
  EcgLead.v4,
  EcgLead.v5,
  EcgLead.v6,
];
