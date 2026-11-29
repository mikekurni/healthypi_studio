import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/recording_models.dart';
import 'package:healthypi_studio/services/biosignal_file_writer.dart';
import 'package:healthypi_studio/services/filter_chain_controller.dart';
import 'package:healthypi_studio/services/recording_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('hpi_clinical_report');
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  Future<File> writeRecording() async {
    final channels = [
      ChannelInfo(id: 'ecg1', name: 'ECG I', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg2', name: 'ECG II', unit: 'mV', samplingRate: 500),
      ChannelInfo(id: 'ecg3', name: 'ECG V1', unit: 'mV', samplingRate: 500),
    ];
    final samples = [
      for (var i = 0; i < 500; i++)
        MultiChannelSample(
          sequenceNumber: i,
          timestampMicros: i * 2000,
          values: {
            'ecg1': 0.5 * math.sin(2 * math.pi * 1.2 * i / 500),
            'ecg2': 0.7 * math.sin(2 * math.pi * 1.2 * i / 500 + 0.2),
            'ecg3': -0.4 * math.sin(2 * math.pi * 1.2 * i / 500 + 0.4),
          },
        ),
    ];
    final file = File('${tmp.path}/recording.hpd');
    final writer = BiosignalFileWriter(file);
    await writer.writeHeader(RecordingMetadata(
      deviceId: 'healthy-pi-6',
      deviceName: 'HealthyPi 6',
      channels: channels,
      recordingDuration: const Duration(seconds: 1),
      totalSamples: samples.length,
      sessionMetadata: SessionMetadata(
        protocolName: 'rest',
        location: 'Lab',
        customTags: const {
          'patientName': 'Willy McKee',
          'patientId': '123123',
          'height': '6 ft 3 in',
          'weight': '223 lbs',
          'comments': 'Resting supine.',
        },
      ),
    ));
    await writer.writeSamples(samples);
    await writer.finalize();
    return file;
  }

  test('clinical report exports a PDF file', () async {
    final input = await writeRecording();
    final service = RecordingExportService();

    final path = await service.exportClinicalReport(
      inputFilePath: input.path,
      outputDirectory: tmp,
      paperSpeedMmPerSec: 25,
      gainMmPerMv: 10,
      filterSpec: const EcgFilterSpec(
        enabled: true,
        highPassHz: 0.5,
        lowPassHz: 40,
        notchEnabled: true,
        mainsHz: 50,
      ),
    );

    expect(path, isNotNull);
    final output = File(path!);
    expect(await output.exists(), isTrue);
    expect(await output.length(), greaterThan(0));
  });

  test('missing recording returns null with an error', () async {
    final service = RecordingExportService();

    final path = await service.exportClinicalReport(
      inputFilePath: '${tmp.path}/nope.hpd',
      outputDirectory: tmp,
      paperSpeedMmPerSec: 25,
      gainMmPerMv: 10,
    );

    expect(path, isNull);
    expect(service.error, contains('Report export failed'));
  });
}
