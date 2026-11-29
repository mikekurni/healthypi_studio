import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/shell/studio_settings.dart';

void main() {
  test('defaults to digital view', () {
    final s = StudioSettings();
    expect(s.viewMode, ViewMode.digital);
    expect(s.paperSpeedMmPerSec, 25);
    expect(s.gainMmPerMv, 10);
  });
}

