import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_layout.dart';
import 'ecg_report_measurements.dart';
import 'ecg_report_reader.dart';
import 'ecg_report_series.dart';
import '../utils/measurement_units.dart';

/// Facts printed on the report summary page.
class EcgReportSummary {
  const EcgReportSummary({
    required this.patientName,
    required this.patientId,
    this.age,
    this.gender,
    this.height,
    this.weight,
    required this.recordedAt,
    required this.deviceName,
    this.location,
    required this.recordingDurationSeconds,
    required this.recordingTotalSamples,
    required this.reportWindowSeconds,
    required this.reportWindowSamples,
    required this.sampleRate,
    required this.paperSpeedMmPerSec,
    required this.gainMmPerMv,
    this.filterDescription = 'None',
    this.interpretation = '',
    this.comments = '',
    this.heartRateBpm,
    required this.recordedLeads,
    required this.missingLeads,
  });

  /// Builds the summary from the loaded window and lead series.
  factory EcgReportSummary.fromSeries({
    required EcgReportSeries series,
    required EcgReportWindow window,
    String? patientName,
    String? patientId,
    int? age,
    String? gender,
    String? height,
    String? weight,
    String? location,
    required double paperSpeedMmPerSec,
    required double gainMmPerMv,
    String filterDescription = 'None',
    String? comments,
    bool metricUnits = true,
  }) {
    final tags = window.metadata.sessionMetadata?.customTags ?? const {};
    final subject = window.metadata.subjectMetadata;
    final heightCm = double.tryParse(tags['heightCm'] ?? '');
    final weightKg = double.tryParse(tags['weightKg'] ?? '');
    return EcgReportSummary(
      patientName: patientName ?? tags['patientName'] ?? '',
      patientId: patientId ?? tags['patientId'] ?? subject?.subjectId ?? '',
      age: age ?? subject?.age,
      gender: gender ?? subject?.gender,
      height: height ??
          (heightCm != null
              ? formatHeight(heightCm, metric: metricUnits)
              : _legacyMeasurement(
                  tags['height'],
                  metric: metricUnits,
                  isHeight: true,
                )),
      weight: weight ??
          (weightKg != null
              ? formatWeight(weightKg, metric: metricUnits)
              : _legacyMeasurement(
                  tags['weight'],
                  metric: metricUnits,
                  isHeight: false,
                )),
      recordedAt: window.metadata.createdAt,
      deviceName: ecgReportDeviceName(
        window.metadata.deviceName,
        window.metadata.deviceId,
      ),
      location: location ?? window.metadata.sessionMetadata?.location ?? '',
      recordingDurationSeconds:
          window.metadata.recordingDuration.inMicroseconds / 1e6,
      recordingTotalSamples: window.metadata.totalSamples,
      reportWindowSeconds: window.windowSeconds,
      reportWindowSamples: window.sampleCount,
      sampleRate: window.sampleRate,
      paperSpeedMmPerSec: paperSpeedMmPerSec,
      gainMmPerMv: gainMmPerMv,
      filterDescription: filterDescription,
      interpretation: '',
      comments: comments ?? tags['comments'] ?? '',
      heartRateBpm: measureEcgReport(series).heartRateBpm,
      recordedLeads: series.leads.values
          .where((lead) => lead.available)
          .map((lead) => lead.lead)
          .toList(),
      missingLeads: series.missingLeads.toList(),
    );
  }

  final String patientName;
  final String patientId;
  final int? age;
  final String? gender;
  final String? height;
  final String? weight;

  final DateTime recordedAt;
  final String deviceName;
  final String? location;

  final double recordingDurationSeconds;
  final int recordingTotalSamples;
  final double reportWindowSeconds;
  final int reportWindowSamples;
  final double sampleRate;

  final double paperSpeedMmPerSec;
  final double gainMmPerMv;
  final String filterDescription;
  final String interpretation;
  final String comments;
  final int? heartRateBpm;

  final List<EcgLead> recordedLeads;
  final List<EcgLead> missingLeads;
}

/// One label/value row on the summary page.
class EcgReportSummaryRow {
  const EcgReportSummaryRow({required this.label, required this.value});

  final String label;
  final String value;
}

/// One titled block on the summary page.
class EcgReportSummarySection {
  const EcgReportSummarySection({required this.title, required this.rows});

  final String title;
  final List<EcgReportSummaryRow> rows;
}

/// All summary content, without any invented clinical measurements.
List<EcgReportSummarySection> ecgReportSummarySections(
  EcgReportSummary summary,
) =>
    [
      EcgReportSummarySection(
        title: 'Patient Details',
        rows: [
          EcgReportSummaryRow(
            label: 'Name',
            value: ecgReportValue(summary.patientName),
          ),
          EcgReportSummaryRow(
            label: 'ID',
            value: ecgReportValue(summary.patientId),
          ),
          EcgReportSummaryRow(
            label: 'Age',
            value: summary.age?.toString() ?? '--',
          ),
          EcgReportSummaryRow(
            label: 'Gender',
            value: ecgReportValue(summary.gender),
          ),
          EcgReportSummaryRow(
            label: 'Height',
            value: ecgReportValue(summary.height),
          ),
          EcgReportSummaryRow(
            label: 'Weight',
            value: ecgReportValue(summary.weight),
          ),
        ],
      ),
      EcgReportSummarySection(
        title: 'Recording Details',
        rows: [
          EcgReportSummaryRow(
            label: 'Recorded',
            value: ecgReportFormatDateTime(summary.recordedAt),
          ),
          EcgReportSummaryRow(
            label: 'Device',
            value: ecgReportValue(summary.deviceName),
          ),
          EcgReportSummaryRow(
            label: 'Location',
            value: ecgReportValue(summary.location),
          ),
        ],
      ),
      EcgReportSummarySection(
        title: 'Recording Summary',
        rows: [
          EcgReportSummaryRow(
            label: 'Recording duration',
            value: '${ecgReportFormatNumber(summary.recordingDurationSeconds)} s',
          ),
          EcgReportSummaryRow(
            label: 'Recording samples',
            value: summary.recordingTotalSamples.toString(),
          ),
          EcgReportSummaryRow(
            label: 'Report window',
            value: '${ecgReportFormatNumber(summary.reportWindowSeconds)} s',
          ),
          EcgReportSummaryRow(
            label: 'Window samples',
            value: summary.reportWindowSamples.toString(),
          ),
          EcgReportSummaryRow(
            label: 'Sample rate',
            value: '${ecgReportFormatNumber(summary.sampleRate)} Hz',
          ),
        ],
      ),
      EcgReportSummarySection(
        title: 'Leads',
        rows: [
          EcgReportSummaryRow(
            label: 'Recorded',
            value: _formatLeads(summary.recordedLeads),
          ),
          EcgReportSummaryRow(
            label: 'Not recorded',
            value: _formatLeads(summary.missingLeads),
          ),
        ],
      ),
      EcgReportSummarySection(
        title: 'Settings',
        rows: [
          EcgReportSummaryRow(
            label: 'Paper speed',
            value: '${ecgReportFormatNumber(summary.paperSpeedMmPerSec)} mm/s',
          ),
          EcgReportSummaryRow(
            label: 'Gain',
            value: '${ecgReportFormatNumber(summary.gainMmPerMv)} mm/mV',
          ),
          EcgReportSummaryRow(
            label: 'Filter',
            value: ecgReportValue(summary.filterDescription),
          ),
        ],
      ),
      EcgReportSummarySection(
        title: 'Interpretation (device AI)',
        rows: [
          EcgReportSummaryRow(
            label: 'Notes',
            value: ecgReportValue(summary.interpretation),
          ),
        ],
      ),
      EcgReportSummarySection(
        title: 'Comments',
        rows: [
          EcgReportSummaryRow(
            label: 'Notes',
            value: ecgReportValue(summary.comments),
          ),
        ],
      ),
    ];

/// A4 landscape summary page.
pw.Page ecgReportSummaryPage({
  required EcgReportSummary summary,
  required pw.Font font,
  pw.Widget? header,
  pw.Widget? footer,
}) {
  final sections = ecgReportSummarySections(summary);
  final left = sections.take(3).toList();
  final right = sections.skip(3).toList();

  return pw.Page(
    pageFormat: PdfPageFormat.a4.landscape,
    build: (context) => pw.Padding(
      padding: const pw.EdgeInsets.only(
        left: kEcgReportHorizontalMarginPt,
        right: kEcgReportHorizontalMarginPt,
        top: kEcgReportTopMarginPt,
        bottom: kEcgReportBottomMarginPt,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.SizedBox(
            height: kEcgReportHeaderHeightPt,
            child: header ?? _defaultHeader(font),
          ),
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      for (final section in left) _section(font, section),
                    ],
                  ),
                ),
                pw.SizedBox(width: 24),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      for (final section in right) _section(font, section),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(
            height: kEcgReportFooterHeightPt,
            child: footer ?? pw.SizedBox(),
          ),
        ],
      ),
    ),
  );
}

pw.Widget _defaultHeader(pw.Font font) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'ECG Report Summary',
          style: pw.TextStyle(
            font: font,
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );

pw.Widget _section(pw.Font font, EcgReportSummarySection section) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          section.title,
          style: pw.TextStyle(
            font: font,
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        for (final row in section.rows)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 96,
                  child: pw.Text(
                    row.label,
                    style: pw.TextStyle(font: font, fontSize: 8),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    row.value,
                    style: pw.TextStyle(font: font, fontSize: 8),
                  ),
                ),
              ],
            ),
          ),
        pw.SizedBox(height: 10),
      ],
    );

String ecgReportValue(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? '--' : trimmed;
}

String ecgReportFormatNumber(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
}

String _formatLeads(List<EcgLead> leads) =>
    leads.isEmpty ? 'None' : leads.map((lead) => lead.label).join(', ');

String ecgReportFormatDateTime(DateTime value) {
  String two(int number) => number.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)} '
      '${two(value.hour)}:${two(value.minute)}';
}


/// Report branding. Old recordings were written as HealthyPi6; the report
/// always shows PortaCardio 6, with a simulated marker only for demo data.
String ecgReportDeviceName(String deviceName, String deviceId) {
  final simulated =
      '$deviceName $deviceId'.toLowerCase().contains('simulated');
  return simulated ? 'PortaCardio 6 (simulated)' : 'PortaCardio 6';
}


String _legacyMeasurement(
  String? raw, {
  required bool metric,
  required bool isHeight,
}) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return '';
  final value = double.tryParse(text);
  if (value == null) return text;

  final canonical = isHeight
      ? heightCmFromInput(value, metric: metric)
      : weightKgFromInput(value, metric: metric);
  return isHeight
      ? formatHeight(canonical, metric: metric)
      : formatWeight(canonical, metric: metric);
}
