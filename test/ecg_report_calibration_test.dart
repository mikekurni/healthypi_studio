import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_calibration.dart';
import 'package:healthypi_studio/services/ecg_report_grid.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/ecg_report_trace_renderer.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('calibration pulse is 10 mm high and 5 mm wide at 25 mm/s', () {
    final pulse = ecgReportCalibrationPulse(
      xPt: 10,
      baselinePt: 50,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    expect(pulse.widthPt, closeTo(14.17325, 1e-6));
    expect(pulse.widthPt / kEcgReportMmToPt, closeTo(5, 1e-6));
    expect(pulse.heightPt, closeTo(28.3465, 1e-6));
    expect(pulse.heightPt / kEcgReportMmToPt, closeTo(10, 1e-6));
    expect(pulse.points.length, 4);
    expect(pulse.points[0].xPt, 10);
    expect(pulse.points[0].yPt, 50);
    expect(pulse.points[1].yPt, closeTo(78.3465, 1e-6));
    expect(pulse.points[3].xPt, closeTo(24.17325, 1e-6));
    expect(pulse.points[3].yPt, 50);
  });

  test('50 mm/s doubles the pulse width for the same 200 ms', () {
    final pulse = ecgReportCalibrationPulse(
      xPt: 0,
      baselinePt: 50,
      speedMmPerSec: 50,
      gainMmPerMv: 10,
    );

    expect(pulse.widthPt, closeTo(28.3465, 1e-6));
    expect(pulse.widthPt / kEcgReportMmToPt, closeTo(10, 1e-6));
  });

  test('20 mm/mV doubles the pulse height', () {
    final pulse = ecgReportCalibrationPulse(
      xPt: 0,
      baselinePt: 50,
      speedMmPerSec: 25,
      gainMmPerMv: 20,
    );

    expect(pulse.heightPt, closeTo(56.693, 1e-6));
    expect(pulse.heightPt / kEcgReportMmToPt, closeTo(20, 1e-6));
  });

  test('pulse paints with grid and trace into a PDF page', () async {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    final series = buildEcgReportSeries(EcgReportWindow(
      metadata: RecordingMetadata(deviceId: 'HealthyPi 6', channels: channels),
      channels: channels,
      timesSeconds: const [0, 0.1, 0.2, 0.3, 0.4],
      samplesByChannel: {
        'ecg1': [0, 0.5, 0, -0.5, 0],
        'ecg2': [0, 0, 0, 0, 0],
        'ecg3': [0, 0, 0, 0, 0],
      },
    ));

    const cell = EcgReportCellRect(
      leftPt: 0,
      bottomPt: 0,
      widthPt: 100,
      heightPt: 50,
    );

    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat(200, 200),
      build: (context) => pw.CustomPaint(
        size: PdfPoint(cell.widthPt, cell.heightPt),
        painter: (canvas, size) {
          paintEcgReportGrid(canvas, size);
          paintEcgReportTrace(
            canvas,
            series,
            lead: EcgLead.i,
            cell: cell,
            startSeconds: 0,
            endSeconds: 0.5,
            speedMmPerSec: 25,
            gainMmPerMv: 10,
          );
          paintEcgReportCalibrationPulse(
            canvas,
            cell,
            baselinePt: cell.centerPt,
            speedMmPerSec: 25,
            gainMmPerMv: 10,
          );
        },
      ),
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
