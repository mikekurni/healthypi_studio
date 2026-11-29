import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_header_footer.dart';
import 'package:healthypi_studio/services/ecg_report_labels.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_pack.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/ecg_report_summary_page.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final channels = [
    ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
  ];

  EcgReportSeries series() => buildEcgReportSeries(EcgReportWindow(
        metadata: RecordingMetadata(
          deviceId: 'healthy-pi-6',
          deviceName: 'HealthyPi 6',
          channels: channels,
        ),
        channels: channels,
        timesSeconds: const [0, 0.1, 0.2, 0.3, 0.4],
        samplesByChannel: {
          'ecg1': [0, 0.5, 0, -0.5, 0],
          'ecg2': [0, 0.4, 0, -0.4, 0],
          'ecg3': [0, 0.3, 0, -0.3, 0],
        },
      ));

  EcgReportSummary summary() => EcgReportSummary(
        patientName: 'Willy McKee',
        patientId: '123123',
        age: 61,
        gender: 'M',
        height: '6 ft 3 in',
        weight: '223 lbs',
        recordedAt: DateTime(2026, 11, 29, 18, 47),
        deviceName: 'HealthyPi 6',
        location: 'Room 2',
        recordingDurationSeconds: 10,
        recordingTotalSamples: 5000,
        reportWindowSeconds: 10,
        reportWindowSamples: 5000,
        sampleRate: 500,
        paperSpeedMmPerSec: 25,
        gainMmPerMv: 10,
        interpretation: 'Normal sinus rhythm',
        comments: 'Resting supine.',
        recordedLeads: const [
          EcgLead.i,
          EcgLead.ii,
          EcgLead.iii,
          EcgLead.avr,
          EcgLead.avl,
          EcgLead.avf,
          EcgLead.v1,
        ],
        missingLeads: const [
          EcgLead.v2,
          EcgLead.v3,
          EcgLead.v4,
          EcgLead.v5,
          EcgLead.v6,
        ],
      );

  test('25 mm/s pack has four A4 landscape pages', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = buildEcgReportDocument(
      series: series(),
      summary: summary(),
      font: font,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      printedAt: DateTime(2026, 11, 29),
      appVersion: '1.1.0',
    );

    final pages = doc.document.pdfPageList.pages;
    expect(pages.length, 4);
    for (final page in pages) {
      expect(page.pageFormat.width, closeTo(841.89, 0.01));
      expect(page.pageFormat.height, closeTo(595.28, 0.01));
    }

    final specs = ecgReportPageSpecs(
      windowSeconds: 10,
      speedMmPerSec: 25,
    );
    expect(specs.map((spec) => spec.kind.title), [
      '3x4 Simultaneous ECG Report',
      '6x1 Limb Leads ECG Report',
      '6x1 Chest Leads ECG Report',
      'ECG Report Summary',
    ]);
    expect(specs.map((spec) => spec.pageNumber), [1, 2, 3, 4]);
    expect(specs.every((spec) => spec.pageCount == 4), isTrue);

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(10000));
  });

  test('50 mm/s pack has seven A4 landscape pages', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = buildEcgReportDocument(
      series: series(),
      summary: summary(),
      font: font,
      speedMmPerSec: 50,
      gainMmPerMv: 10,
      printedAt: DateTime(2026, 11, 29),
      appVersion: '1.1.0',
    );

    final pages = doc.document.pdfPageList.pages;
    expect(pages.length, 7);
    for (final page in pages) {
      expect(page.pageFormat.width, closeTo(841.89, 0.01));
      expect(page.pageFormat.height, closeTo(595.28, 0.01));
    }
    expect(
      await doc.save(),
      isNotEmpty,
    );
  });

  test('pack carries the reference lead order and Not recorded labels', () {
    expect(
      kEcgReport3x4Rows.expand((row) => row).map((lead) => lead.label),
      ['I', 'aVR', 'V1', 'V4', 'II', 'aVL', 'V2', 'V5', 'III', 'aVF', 'V3', 'V6'],
    );
    expect(kEcgReportLimbLeads.map((lead) => lead.label),
        ['I', 'II', 'III', 'aVR', 'aVL', 'aVF']);
    expect(kEcgReportChestLeads.map((lead) => lead.label),
        ['V1', 'V2', 'V3', 'V4', 'V5', 'V6']);

    for (final lead in [
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ]) {
      expect(ecgReportLeadLabelText(lead), contains('Not recorded'));
    }
    for (final lead in [
      EcgLead.i,
      EcgLead.ii,
      EcgLead.iii,
      EcgLead.avr,
      EcgLead.avl,
      EcgLead.avf,
      EcgLead.v1,
    ]) {
      expect(ecgReportLeadLabelText(lead), isNot(contains('Not recorded')));
    }
  });

  test('footer prints scale, filter, review, page, and print date', () {
    final footer = ecgReportFooterContent(
      summary: summary(),
      pageNumber: 1,
      pageCount: 4,
      printedAt: DateTime(2026, 11, 29),
      appVersion: '1.1.0',
    );

    expect(footer.scale, 'Scale: 25 mm/s  10 mm/mV  5 mm/sqr.');
    expect(footer.filter, 'Filter: None');
    expect(footer.review, 'Data must be reviewed by a qualified physician.');
    expect(footer.page, 'Page 1 of 4');
    expect(footer.printed, 'Printed 2026-11-29 · PortaStudio 1.1.0');
  });
}
