import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_labels.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_page_6x1.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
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
          deviceId: 'HealthyPi 6',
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

  test('6x1 limb layout has six rows in reference order', () {
    final cells = ecgReport6x1Cells(
      leads: kEcgReportLimbLeads,
      pageStartSeconds: 0,
      speedMmPerSec: 25,
    );

    expect(cells.length, 6);
    expect(cells.map((cell) => cell.lead), [
      EcgLead.i,
      EcgLead.ii,
      EcgLead.iii,
      EcgLead.avr,
      EcgLead.avl,
      EcgLead.avf,
    ]);
  });

  test('6x1 rows span 10 s at 25 mm/s', () {
    final cells = ecgReport6x1Cells(
      leads: kEcgReportLimbLeads,
      pageStartSeconds: 0,
      speedMmPerSec: 25,
    );

    for (final cell in cells) {
      expect(cell.startSeconds, closeTo(0, 1e-9));
      expect(cell.endSeconds, closeTo(10, 1e-9));
    }
  });

  test('6x1 rows span 5 s at 50 mm/s and respect the page start', () {
    final cells = ecgReport6x1Cells(
      leads: kEcgReportLimbLeads,
      pageStartSeconds: 10,
      speedMmPerSec: 50,
    );

    for (final cell in cells) {
      expect(cell.startSeconds, closeTo(10, 1e-9));
      expect(cell.endSeconds, closeTo(15, 1e-9));
    }
  });

  test('6x1 limb page builds and saves', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = pw.Document();
    doc.addPage(ecgReport6x1LimbPage(
      series: series(),
      font: font,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });

  test('6x1 chest layout has V1 real and V2-V6 flat and labelled', () {
    final cells = ecgReport6x1Cells(
      leads: kEcgReportChestLeads,
      pageStartSeconds: 0,
      speedMmPerSec: 25,
    );
    final report = series();

    expect(cells.map((cell) => cell.lead), [
      EcgLead.v1,
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ]);
    expect(report.lead(EcgLead.v1).available, isTrue);
    for (final lead in kEcgReportChestLeads.skip(1)) {
      expect(report.lead(lead).available, isFalse);
      expect(
        ecgReportLeadLabelText(
          lead,
          available: report.lead(lead).available,
        ),
        contains('Not recorded'),
      );
    }
  });

  test('6x1 chest page builds and saves', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = pw.Document();
    doc.addPage(ecgReport6x1ChestPage(
      series: series(),
      font: font,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
