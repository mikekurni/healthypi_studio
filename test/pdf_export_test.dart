import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/recording_export_service.dart';

void main() {
  test('exportToPDF returns null for missing file', () async {
    final svc = RecordingExportService();
    final result = await svc.exportToPDF(inputFilePath: '/no/such/file.hpd');
    expect(result, isNull);
  });
}

