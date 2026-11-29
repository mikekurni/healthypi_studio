import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_pack.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/ecg_report_summary_page.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  EcgReportSummary summary({double windowSeconds = 10}) => EcgReportSummary(
        patientName: 'Mike',
        patientId: 'S-001',
        recordedAt: DateTime(2026, 11, 29, 18, 47),
        deviceName: 'HealthyPi 6',
        recordingDurationSeconds: 10,
        recordingTotalSamples: 5000,
        reportWindowSeconds: windowSeconds,
        reportWindowSamples: 5000,
        sampleRate: 500,
        paperSpeedMmPerSec: 25,
        gainMmPerMv: 10,
        recordedLeads: const [EcgLead.i, EcgLead.ii, EcgLead.v1],
        missingLeads: const [EcgLead.v2, EcgLead.v3, EcgLead.v4, EcgLead.v5, EcgLead.v6],
      );

  EcgReportSeries series() {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    return buildEcgReportSeries(EcgReportWindow(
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
  }

  test('25 mm/s makes one page per format plus summary', () {
    final specs = ecgReportPageSpecs(
      windowSeconds: 10,
      speedMmPerSec: 25,
    );

    expect(specs.length, 4);
    expect(specs.map((spec) => spec.kind), [
      EcgReportPageKind.threeByFour,
      EcgReportPageKind.sixByOneLimb,
      EcgReportPageKind.sixByOneChest,
      EcgReportPageKind.summary,
    ]);
    expect(specs.map((spec) => spec.pageNumber), [1, 2, 3, 4]);
    expect(specs.every((spec) => spec.pageCount == 4), isTrue);
    expect(specs[0].startSeconds, closeTo(0, 1e-9));
    expect(specs[0].endSeconds, closeTo(10, 1e-9));
    expect(specs[3].isSummary, isTrue);
  });

  test('50 mm/s makes two pages per format plus summary', () {
    final specs = ecgReportPageSpecs(
      windowSeconds: 10,
      speedMmPerSec: 50,
    );

    expect(specs.length, 7);
    expect(specs.map((spec) => spec.kind), [
      EcgReportPageKind.threeByFour,
      EcgReportPageKind.threeByFour,
      EcgReportPageKind.sixByOneLimb,
      EcgReportPageKind.sixByOneLimb,
      EcgReportPageKind.sixByOneChest,
      EcgReportPageKind.sixByOneChest,
      EcgReportPageKind.summary,
    ]);
    expect(specs.map((spec) => spec.pageNumber), [1, 2, 3, 4, 5, 6, 7]);
    expect(specs[0].startSeconds, closeTo(0, 1e-9));
    expect(specs[0].endSeconds, closeTo(5, 1e-9));
    expect(specs[1].startSeconds, closeTo(5, 1e-9));
    expect(specs[1].endSeconds, closeTo(10, 1e-9));
    expect(specs[2].startSeconds, closeTo(0, 1e-9));
    expect(specs[3].startSeconds, closeTo(5, 1e-9));
  });

  test('a short recording still gets one timed page per format', () {
    final specs = ecgReportPageSpecs(
      windowSeconds: 3,
      speedMmPerSec: 50,
    );

    expect(specs.length, 4);
    expect(specs[0].startSeconds, closeTo(0, 1e-9));
    expect(specs[0].endSeconds, closeTo(5, 1e-9));
  });

  test('a 25 s window gives three timed pages per format', () {
    final specs = ecgReportPageSpecs(
      windowSeconds: 25,
      speedMmPerSec: 25,
    );

    expect(specs.length, 10);
    expect(specs[0].startSeconds, closeTo(0, 1e-9));
    expect(specs[1].startSeconds, closeTo(10, 1e-9));
    expect(specs[2].startSeconds, closeTo(20, 1e-9));
    expect(specs[9].isSummary, isTrue);
  });

  test('document pack saves with the expected page count', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = buildEcgReportDocument(
      series: series(),
      summary: summary(),
      font: font,
      speedMmPerSec: 50,
      gainMmPerMv: 10,
    );

    expect(doc.document.pdfPageList.pages.length, 7);
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
