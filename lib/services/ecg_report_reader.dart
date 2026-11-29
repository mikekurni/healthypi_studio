import 'dart:io';

import '../models/recording_models.dart';
import 'biosignal_file_reader.dart';

/// Samples read from a recording for the ECG report window.
///
/// Timestamps are relative to the first sample, so the report can map time to
/// paper distance instead of sample index.
class EcgReportWindow {
  const EcgReportWindow({
    required this.metadata,
    required this.channels,
    required this.timesSeconds,
    required this.samplesByChannel,
  });

  final RecordingMetadata metadata;
  final List<ChannelInfo> channels;
  final List<double> timesSeconds;
  final Map<String, List<double>> samplesByChannel;

  int get sampleCount => timesSeconds.length;

  double get sampleRate =>
      channels.isEmpty ? 0 : channels.first.samplingRate;

  double get windowSeconds => timesSeconds.isEmpty ? 0 : timesSeconds.last;

  bool get isEmpty => timesSeconds.isEmpty;
}

/// Reads at most [maxSeconds] of samples from [file], using timestamps.
///
/// The window starts at the first sample, not at zero, and ends when the
/// elapsed time reaches [maxSeconds]. Missing channel values become NaN so the
/// renderer skips them instead of drawing a false zero.
Future<EcgReportWindow> readEcgReportWindow({
  required File file,
  int maxSeconds = 10,
}) async {
  assert(maxSeconds > 0);
  final reader = BiosignalFileReader(file);
  await reader.open();
  try {
    final metadata = await reader.readHeader();
    if (metadata.channels.isEmpty) {
      throw RecordingException('No channels');
    }

    final samplesByChannel = <String, List<double>>{
      for (final channel in metadata.channels) channel.id: <double>[],
    };
    final timesSeconds = <double>[];
    int? firstMicros;

    await for (final sample in reader.readSamples()) {
      firstMicros ??= sample.timestampMicros;
      final elapsedMicros = sample.timestampMicros - firstMicros;
      if (elapsedMicros >= maxSeconds * Duration.microsecondsPerSecond) {
        break;
      }

      timesSeconds.add(elapsedMicros / Duration.microsecondsPerSecond);
      for (final channel in metadata.channels) {
        samplesByChannel[channel.id]!.add(
          sample.values[channel.id] ?? double.nan,
        );
      }
    }

    return EcgReportWindow(
      metadata: metadata,
      channels: metadata.channels,
      timesSeconds: timesSeconds,
      samplesByChannel: samplesByChannel,
    );
  } finally {
    await reader.close();
  }
}
