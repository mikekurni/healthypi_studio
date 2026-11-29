/// Assigns one timestamp per recorded sample.
///
/// The bridge used to stamp a whole flush batch with one `DateTime.now()`.
/// At 500 Hz that put ~50 samples on the same x position. This clock keeps
/// every sample on its own time step instead.
class RecordingSampleClock {
  RecordingSampleClock({
    required double samplingRate,
    int startMicros = 0,
  })  : intervalMicros = _intervalFor(samplingRate),
        _nextMicros = startMicros;

  static int _intervalFor(double samplingRate) {
    if (samplingRate <= 0) {
      throw ArgumentError.value(samplingRate, 'samplingRate', 'must be > 0');
    }
    final interval =
        (Duration.microsecondsPerSecond / samplingRate).round();
    if (interval <= 0) {
      throw ArgumentError.value(samplingRate, 'samplingRate', 'too high');
    }
    return interval;
  }

  final int intervalMicros;
  int _nextMicros;

  int get nextMicros => _nextMicros;

  /// Timestamp for the next sample, then advance one sample interval.
  int next() {
    final value = _nextMicros;
    _nextMicros += intervalMicros;
    return value;
  }

  void reset({int startMicros = 0}) {
    _nextMicros = startMicros;
  }
}
