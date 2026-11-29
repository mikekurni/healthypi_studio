import 'dart:io';

import '../models/recording_models.dart';
import 'biosignal_file_reader.dart';
import 'ecg_report_timestamps.dart';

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
    this.repairedTimestampCount = 0,
  });

  final RecordingMetadata metadata;
  final List<ChannelInfo> channels;
  final List<double> timesSeconds;
  final Map<String, List<double>> samplesByChannel;

  /// Samples whose timestamp had to be rebuilt because an older recording
  /// stamped a whole flush batch with one time.
  final int repairedTimestampCount;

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
    final rawTimesSeconds = <double>[];
    int? firstMicros;

    await for (final sample in reader.readSamples()) {
      firstMicros ??= sample.timestampMicros;
      final elapsedMicros = sample.timestampMicros - firstMicros;
      if (elapsedMicros >= maxSeconds * Duration.microsecondsPerSecond) {
        break;
      }

      rawTimesSeconds.add(elapsedMicros / Duration.microsecondsPerSecond);
      for (final channel in metadata.channels) {
        samplesByChannel[channel.id]!.add(
          sample.values[channel.id] ?? double.nan,
        );
      }
    }

    final repaired = repairEcgReportTimestamps(
      timesSeconds: rawTimesSeconds,
      sampleRateHz: _reportSampleRate(metadata.channels),
    );

    return EcgReportWindow(
      metadata: metadata,
      channels: metadata.channels,
      timesSeconds: repaired.timesSeconds,
      samplesByChannel: samplesByChannel,
      repairedTimestampCount: repaired.repairedSamples,
    );
  } finally {
    await reader.close();
  }
}


double _reportSampleRate(List<ChannelInfo> channels) {
  for (final id in ['ecg1', 'ecg2', 'ecg3']) {
    for (final channel in channels) {
      if (channel.id == id && channel.samplingRate > 0) {
        return channel.samplingRate;
      }
    }
  }
  for (final channel in channels) {
    if (channel.samplingRate > 0) return channel.samplingRate;
  }
  return 500;
}
