import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/shell/studio_settings.dart';

void main() {
  test('default recording duration preset is manual', () {
    final s = StudioSettings();
    expect(s.recordingDurationPreset, RecordingDurationPreset.manual);
  });
}

