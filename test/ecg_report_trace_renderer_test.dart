import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_grid.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/ecg_report_trace_renderer.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  final channels = [
    ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
    ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
  ];

  EcgReportSeries series({
    required Map<String, List<double>> samplesByChannel,
    required List<double> timesSeconds,
  }) =>
      buildEcgReportSeries(EcgReportWindow(
        metadata: RecordingMetadata(
          deviceId: 'HealthyPi 6',
          channels: channels,
        ),
        channels: channels,
        timesSeconds: timesSeconds,
        samplesByChannel: samplesByChannel,
      ));

  const cell = EcgReportCellRect(
    leftPt: 0,
    bottomPt: 0,
    widthPt: 100,
    heightPt: 50,
  );

  test('available lead is centred on its median', () {
    final report = series(
      samplesByChannel: {
        'ecg1': [0.5, 0.5, 0.5],
        'ecg2': [0, 0, 0],
        'ecg3': [0, 0, 0],
      },
      timesSeconds: const [0, 0.002, 0.004],
    );

    final trace = ecgReportTraceForCell(
      report,
      lead: EcgLead.i,
      cell: cell,
      startSeconds: 0,
      endSeconds: 0.01,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    expect(trace.clipped, isFalse);
    for (final point in trace.segments.single) {
      expect(point.yPt, closeTo(25, 1e-6));
    }
  });

  test('missing lead is a flat baseline at the cell centre', () {
    final report = series(
      samplesByChannel: {
        'ecg1': [0, 0, 0],
        'ecg2': [0, 0, 0],
        'ecg3': [0, 0, 0],
      },
      timesSeconds: const [0, 0.002, 0.004],
    );

    final trace = ecgReportTraceForCell(
      report,
      lead: EcgLead.v2,
      cell: cell,
      startSeconds: 0,
      endSeconds: 0.01,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    final points = trace.segments.single;
    expect(points.length, 2);
    expect(points.every((point) => point.yPt == 25), isTrue);
    expect(points.first.xPt, 0);
    expect(points.last.xPt, 100);
  });

  test('3 mV spike clamps to the cell top', () {
    final report = series(
      samplesByChannel: {
        'ecg1': [0, 0, 0, 3],
        'ecg2': [0, 0, 0, 0],
        'ecg3': [0, 0, 0, 0],
      },
      timesSeconds: const [0, 0.03, 0.06, 0.09],
    );

    final trace = ecgReportTraceForCell(
      report,
      lead: EcgLead.i,
      cell: cell,
      startSeconds: 0,
      endSeconds: 0.1,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    expect(trace.clipped, isTrue);
    for (final point in trace.segments.expand((segment) => segment)) {
      expect(point.yPt, lessThanOrEqualTo(50));
      expect(point.yPt, greaterThanOrEqualTo(0));
    }
  });

  test('gap splits the cell trace into two segments', () {
    final report = series(
      samplesByChannel: {
        'ecg1': [0, 0, 0, 0, 0],
        'ecg2': [0, 0, 0, 0, 0],
        'ecg3': [0, 0, 0, 0, 0],
      },
      timesSeconds: const [0, 0.002, 0.004, 0.106, 0.108],
    );

    final trace = ecgReportTraceForCell(
      report,
      lead: EcgLead.i,
      cell: cell,
      startSeconds: 0,
      endSeconds: 0.2,
      speedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    expect(trace.segments.length, 2);
  });

  test('grid and trace paint into a PDF page', () async {
    final report = series(
      samplesByChannel: {
        'ecg1': [0, 0.5, 0, -0.5, 0],
        'ecg2': [0, 0, 0, 0, 0],
        'ecg3': [0, 0, 0, 0, 0],
      },
      timesSeconds: const [0, 0.1, 0.2, 0.3, 0.4],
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
            report,
            lead: EcgLead.i,
            cell: cell,
            startSeconds: 0,
            endSeconds: 0.5,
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
