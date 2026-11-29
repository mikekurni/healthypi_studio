import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/shell/studio_settings.dart';

void main() {
  test('StudioSession stores patient and report fields', () {
    final s = StudioSession();
    s.patientName = 'Willy McKee';
    s.patientId = '123123';
    s.age = 61;
    s.gender = 'M';
    s.heightCm = 161;
    s.weightKg = 39;
    s.location = 'Room 2';
    s.comments = 'Resting supine.';

    expect(s.patientName, 'Willy McKee');
    expect(s.patientId, '123123');
    expect(s.age, 61);
    expect(s.gender, 'M');
    expect(s.heightCm, 161);
    expect(s.weightKg, 39);
    expect(s.location, 'Room 2');
    expect(s.comments, 'Resting supine.');
    expect(s.pillLabel, 'S-001 · Willy McKee');
    expect(s.hasPatient, isTrue);
  });

  test('pill falls back to patient ID then session ID', () {
    final s = StudioSession();
    expect(s.pillLabel, 'S-001');
    expect(s.hasPatient, isFalse);

    s.patientId = '123123';
    expect(s.pillLabel, 'S-001 · 123123');
    expect(s.hasPatient, isTrue);

    s.patientName = 'Willy McKee';
    expect(s.pillLabel, 'S-001 · Willy McKee');
  });
}
