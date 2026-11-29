import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:healthypi_studio/services/ecg_report_reader.dart';
import 'package:healthypi_studio/services/ecg_report_series.dart';
import 'package:healthypi_studio/services/ecg_report_summary_page.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final summary = EcgReportSummary(
    patientName: 'Mike',
    patientId: 'S-001',
    age: 47,
    gender: 'M',
    height: '180 cm',
    weight: '75 kg',
    recordedAt: DateTime(2026, 11, 29, 18, 47),
    deviceName: 'HealthyPi 6',
    location: 'Lab',
    recordingDurationSeconds: 10,
    recordingTotalSamples: 5000,
    reportWindowSeconds: 10,
    reportWindowSamples: 5000,
    sampleRate: 500,
    paperSpeedMmPerSec: 25,
    gainMmPerMv: 10,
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

  test('summary has seven sections with real values only', () {
    final sections = ecgReportSummarySections(summary);

    expect(sections.map((section) => section.title), [
      'Patient Details',
      'Recording Details',
      'Recording Summary',
      'Leads',
      'Settings',
      'Interpretation (device AI)',
      'Comments',
    ]);

    final patient = sections[0];
    expect(patient.rows[0].value, 'Mike');
    expect(patient.rows[2].value, '47');
    expect(patient.rows[4].value, '180 cm');

    final recording = sections[1];
    expect(recording.rows[0].value, '2026-11-29 18:47');
    expect(recording.rows[1].value, 'HealthyPi 6');
    expect(recording.rows[2].value, 'Lab');

    final numbers = sections[2];
    expect(numbers.rows[0].value, '10 s');
    expect(numbers.rows[1].value, '5000');
    expect(numbers.rows[2].value, '10 s');
    expect(numbers.rows[3].value, '5000');
    expect(numbers.rows[4].value, '500 Hz');

    final leads = sections[3];
    expect(leads.rows[0].value, 'I, II, III, aVR, aVL, aVF, V1');
    expect(leads.rows[1].value, 'V2, V3, V4, V5, V6');

    final settings = sections[4];
    expect(settings.rows[0].value, '25 mm/s');
    expect(settings.rows[1].value, '10 mm/mV');
    expect(settings.rows[2].value, 'None');

    expect(sections[5].rows[0].value, '--');
    expect(sections[6].rows[0].value, 'Resting supine.');
  });

  test('empty values become -- and empty lead lists become None', () {
    final empty = EcgReportSummary(
      patientName: '',
      patientId: '',
      recordedAt: DateTime(2026),
      deviceName: '',
      recordingDurationSeconds: 0,
      recordingTotalSamples: 0,
      reportWindowSeconds: 0,
      reportWindowSamples: 0,
      sampleRate: 0,
      paperSpeedMmPerSec: 25,
      gainMmPerMv: 10,
      recordedLeads: const [],
      missingLeads: const [],
    );
    final sections = ecgReportSummarySections(empty);

    expect(sections[0].rows[0].value, '--');
    expect(sections[1].rows[1].value, '--');
    expect(sections[3].rows[0].value, 'None');
    expect(sections[3].rows[1].value, 'None');
  });

  test('fromSeries reads metadata and lead availability', () {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    final window = EcgReportWindow(
      metadata: RecordingMetadata(
        deviceId: 'healthy-pi-6',
        deviceName: 'HealthyPi 6',
        channels: channels,
        recordingDuration: const Duration(seconds: 12),
        totalSamples: 6000,
      ),
      channels: channels,
      timesSeconds: const [0, 0.002, 0.004],
      samplesByChannel: {
        'ecg1': [1, 2, 3],
        'ecg2': [4, 5, 6],
        'ecg3': [0.1, 0.2, 0.3],
      },
    );
    final series = buildEcgReportSeries(window);

    final built = EcgReportSummary.fromSeries(
      series: series,
      window: window,
      patientName: 'Mike',
      patientId: 'S-001',
      age: 47,
      gender: 'M',
      paperSpeedMmPerSec: 25,
      gainMmPerMv: 10,
        comments: 'Resting supine.',
    );

    expect(built.comments, 'Resting supine.');
    expect(built.recordedLeads, [
      EcgLead.i,
      EcgLead.ii,
      EcgLead.iii,
      EcgLead.avr,
      EcgLead.avl,
      EcgLead.avf,
      EcgLead.v1,
    ]);
    expect(built.missingLeads, [
      EcgLead.v2,
      EcgLead.v3,
      EcgLead.v4,
      EcgLead.v5,
      EcgLead.v6,
    ]);
    expect(built.recordingDurationSeconds, 12);
    expect(built.recordingTotalSamples, 6000);
    expect(built.reportWindowSeconds, closeTo(0.004, 1e-9));
    expect(built.reportWindowSamples, 3);
    expect(built.sampleRate, 500);
    expect(built.deviceName, 'PortaCardio 6');
  });

  test('summary page builds and saves', () async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'),
    );
    final doc = pw.Document();
    doc.addPage(ecgReportSummaryPage(summary: summary, font: font));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });

  test('fromSeries falls back to session custom tags', () {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    final window = EcgReportWindow(
      metadata: RecordingMetadata(
        deviceId: 'healthy-pi-6',
        deviceName: 'HealthyPi 6',
        channels: channels,
        sessionMetadata: SessionMetadata(
          protocolName: 'rest',
          location: 'Lab',
          customTags: const {
            'patientName': 'Willy McKee',
            'patientId': '123123',
            'heightCm': '161',
            'weightKg': '39',
            'comments': 'Resting supine.',
          },
        ),
      ),
      channels: channels,
      timesSeconds: const [0, 0.002],
      samplesByChannel: {
        'ecg1': [1, 2],
        'ecg2': [4, 5],
        'ecg3': [0.1, 0.2],
      },
    );
    final built = EcgReportSummary.fromSeries(
      series: buildEcgReportSeries(window),
      window: window,
      paperSpeedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    expect(built.patientName, 'Willy McKee');
    expect(built.patientId, '123123');
    expect(built.height, '161 cm');
    expect(built.weight, '39 kg');
    expect(built.location, 'Lab');
    expect(built.comments, 'Resting supine.');
  });

  test('device branding is PortaCardio 6', () {
    expect(
      ecgReportDeviceName('HealthyPi6', 'healthy-pi-6'),
      'PortaCardio 6',
    );
    expect(
      ecgReportDeviceName('HealthyPi6', 'PortaCardio 6 (simulated)'),
      'PortaCardio 6 (simulated)',
    );
    expect(
      ecgReportDeviceName('PortaCardio 6', 'PortaCardio 6'),
      'PortaCardio 6',
    );
  });

  test('fromSeries formats height and weight in imperial units', () {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    final window = EcgReportWindow(
      metadata: RecordingMetadata(
        deviceId: 'healthy-pi-6',
        channels: channels,
        sessionMetadata: SessionMetadata(
          protocolName: 'rest',
          customTags: const {'heightCm': '161', 'weightKg': '39'},
        ),
      ),
      channels: channels,
      timesSeconds: const [0, 0.002],
      samplesByChannel: {
        'ecg1': [1, 2],
        'ecg2': [4, 5],
        'ecg3': [0.1, 0.2],
      },
    );
    final built = EcgReportSummary.fromSeries(
      series: buildEcgReportSeries(window),
      window: window,
      paperSpeedMmPerSec: 25,
      gainMmPerMv: 10,
      metricUnits: false,
    );

    expect(built.height, '5 ft 3.4 in');
    expect(built.weight, '86 lb');
  });

  test('legacy numeric height and weight pick up units', () {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    EcgReportSummary build({
      required String height,
      required String weight,
      required bool metric,
    }) {
      final window = EcgReportWindow(
        metadata: RecordingMetadata(
          deviceId: 'healthy-pi-6',
          channels: channels,
          sessionMetadata: SessionMetadata(
            protocolName: 'rest',
            customTags: {'height': height, 'weight': weight},
          ),
        ),
        channels: channels,
        timesSeconds: const [0, 0.002],
        samplesByChannel: {
          'ecg1': [1, 2],
          'ecg2': [4, 5],
          'ecg3': [0.1, 0.2],
        },
      );
      return EcgReportSummary.fromSeries(
        series: buildEcgReportSeries(window),
        window: window,
        paperSpeedMmPerSec: 25,
        gainMmPerMv: 10,
        metricUnits: metric,
      );
    }

    final metric = build(height: '161', weight: '39', metric: true);
    expect(metric.height, '161 cm');
    expect(metric.weight, '39 kg');

    final imperial = build(height: '63', weight: '86', metric: false);
    expect(imperial.height, '5 ft 3 in');
    expect(imperial.weight, '86 lb');
  });
}
