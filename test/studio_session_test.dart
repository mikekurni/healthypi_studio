import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/shell/studio_settings.dart';

void main() {
  test('StudioSession stores patient and report fields', () {
    final s = StudioSession();
    s.patientName = 'Willy McKee';
    s.patientId = '123123';
    s.age = 61;
    s.gender = 'M';
    s.height = '6 ft 3 in';
    s.weight = '223 lbs';
    s.location = 'Room 2';
    s.comments = 'Resting supine.';
    s.interpretation = 'Normal sinus rhythm';

    expect(s.patientName, 'Willy McKee');
    expect(s.patientId, '123123');
    expect(s.age, 61);
    expect(s.gender, 'M');
    expect(s.height, '6 ft 3 in');
    expect(s.weight, '223 lbs');
    expect(s.location, 'Room 2');
    expect(s.comments, 'Resting supine.');
    expect(s.interpretation, 'Normal sinus rhythm');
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
