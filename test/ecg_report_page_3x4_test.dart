import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_page_3x4.dart';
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

  test('3x4 layout has 12 leads in the reference order', () {
    final layout = ecgReport3x4Layout(
      pageStartSeconds: 0,
      speedMmPerSec: 25,
    );

    expect(layout.leadCells.length, 12);
    expect(layout.leadCells.take(4).map((cell) => cell.lead), [
      EcgLead.i,
      EcgLead.avr,
      EcgLead.v1,
      EcgLead.v4,
    ]);
    expect(layout.leadCells.skip(4).take(4).map((cell) => cell.lead), [
      EcgLead.ii,
      EcgLead.avl,
      EcgLead.v2,
      EcgLead.v5,
    ]);
    expect(layout.leadCells.skip(8).take(4).map((cell) => cell.lead), [
      EcgLead.iii,
      EcgLead.avf,
      EcgLead.v3,
      EcgLead.v6,
    ]);
  });

  test('columns are 2.5 s and the rhythm strip is 10 s at 25 mm/s', () {
    final layout = ecgReport3x4Layout(
      pageStartSeconds: 0,
      speedMmPerSec: 25,
    );

    expect(layout.leadCells[0].startSeconds, closeTo(0, 1e-9));
    expect(layout.leadCells[0].endSeconds, closeTo(2.5, 1e-9));
    expect(layout.leadCells[1].startSeconds, closeTo(2.5, 1e-9));
    expect(layout.leadCells[2].startSeconds, closeTo(5, 1e-9));
    expect(layout.leadCells[3].startSeconds, closeTo(7.5, 1e-9));
    expect(layout.leadCells[3].endSeconds, closeTo(10, 1e-9));
    expect(layout.rhythm.lead, EcgLead.ii);
    expect(layout.rhythm.startSeconds, closeTo(0, 1e-9));
    expect(layout.rhythm.endSeconds, closeTo(10, 1e-9));
  });

  test('50 mm/s halves the page window and keeps pagination continuous', () {
    final layout = ecgReport3x4Layout(
      pageStartSeconds: 10,
      speedMmPerSec: 50,
    );

    expect(layout.leadCells[0].startSeconds, closeTo(10, 1e-9));
    expect(layout.leadCells[0].endSeconds, closeTo(11.25, 1e-9));
    expect(layout.leadCells[1].startSeconds, closeTo(11.25, 1e-9));
    expect(layout.rhythm.startSeconds, closeTo(10, 1e-9));
    expect(layout.rhythm.endSeconds, closeTo(15, 1e-9));
  });

  test('3x4 page builds and saves', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = pw.Document();
    doc.addPage(ecgReport3x4Page(
      series: series(),
      font: font,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
