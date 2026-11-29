import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/recording_sample_clock.dart';

void main() {
  test('500 Hz samples are 2 ms apart', () {
    final clock = RecordingSampleClock(samplingRate: 500);

    expect(clock.next(), 0);
    expect(clock.next(), 2000);
    expect(clock.next(), 4000);
    expect(clock.intervalMicros, 2000);
  });

  test('250 Hz samples are 4 ms apart', () {
    final clock = RecordingSampleClock(samplingRate: 250);

    expect(clock.next(), 0);
    expect(clock.next(), 4000);
    expect(clock.next(), 8000);
  });

  test('reset can restart at a later timestamp', () {
    final clock = RecordingSampleClock(samplingRate: 500);

    clock.next();
    clock.next();
    clock.reset(startMicros: 100000);

    expect(clock.next(), 100000);
    expect(clock.next(), 102000);
  });

  test('invalid sample rate is rejected', () {
    expect(() => RecordingSampleClock(samplingRate: 0), throwsArgumentError);
    expect(() => RecordingSampleClock(samplingRate: -1), throwsArgumentError);
  });
}
