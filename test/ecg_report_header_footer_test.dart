import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_header_footer.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_page_3x4.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/ecg_report_summary_page.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final summary = EcgReportSummary(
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
    comments: 'Resting supine.',
    heartRateBpm: 72,
    recordedLeads: const [EcgLead.i, EcgLead.ii, EcgLead.v1],
    missingLeads: const [
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ],
  );

  test('header has patient, recording, measurement, and text blocks', () {
    final blocks = ecgReportHeaderBlocks(summary);

    expect(blocks.map((block) => block.title), [
      'Patient Details',
      'Recording Details',
      'Measurements',
      'Interpretation (device AI)',
      'Comments',
    ]);
    expect(blocks[0].rows.map((row) => row.value), [
      'Willy McKee',
      '123123',
      '61',
      'M',
      '6 ft 3 in',
      '223 lbs',
    ]);
    expect(blocks[1].rows[0].value, '2026-11-29 18:47');
    expect(blocks[1].rows[1].value, 'HealthyPi 6');
    expect(blocks[1].rows[2].value, 'Room 2');
    expect(blocks[2].rows[0].value, '72 bpm');
    expect(blocks[2].rows.skip(1).every((row) => row.value == '--'), isTrue);
    expect(blocks[3].rows[0].value, '--');
    expect(blocks[4].rows[0].value, 'Resting supine.');
  });

  test('footer has real scale, filter, page, and print date', () {
    final content = ecgReportFooterContent(
      summary: summary,
      pageNumber: 2,
      pageCount: 7,
      printedAt: DateTime(2026, 11, 29),
      appVersion: '1.1.0',
    );

    expect(content.scale, 'Scale: 25 mm/s  10 mm/mV  5 mm/sqr.');
    expect(content.filter, 'Filter: None');
    expect(content.review, 'Data must be reviewed by a qualified physician.');
    expect(content.page, 'Page 2 of 7');
    expect(content.printed, 'Printed 2026-11-29 · PortaStudio 1.1.0');
  });

  test('footer omits an empty version', () {
    final content = ecgReportFooterContent(
      summary: summary,
      pageNumber: 1,
      pageCount: 4,
      printedAt: DateTime(2026, 11, 29),
    );

    expect(content.printed, 'Printed 2026-11-29 · PortaStudio');
  });

  test('page with real header and footer saves', () async {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    final series = buildEcgReportSeries(EcgReportWindow(
      metadata: RecordingMetadata(deviceId: 'healthy-pi-6', channels: channels),
      channels: channels,
      timesSeconds: const [0, 0.1, 0.2, 0.3, 0.4],
      samplesByChannel: {
        'ecg1': [0, 0.5, 0, -0.5, 0],
        'ecg2': [0, 0.4, 0, -0.4, 0],
        'ecg3': [0, 0.3, 0, -0.3, 0],
      },
    ));
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = pw.Document();
    doc.addPage(ecgReport3x4Page(
      series: series,
      font: font,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
      header: ecgReportHeader(
        summary: summary,
        title: '3x4 Simultaneous ECG Report',
        font: font,
      ),
      footer: ecgReportFooter(
        content: ecgReportFooterContent(
          summary: summary,
          pageNumber: 1,
          pageCount: 4,
          printedAt: DateTime(2026, 11, 29),
          appVersion: '1.1.0',
        ),
        font: font,
      ),
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
