import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/shell/studio_settings.dart';

void main() {
  test('StudioSession stores age and gender', () {
    final s = StudioSession();
    s.age = 61;
    s.gender = 'M';
    expect(s.age, 61);
    expect(s.gender, 'M');
  });
}

