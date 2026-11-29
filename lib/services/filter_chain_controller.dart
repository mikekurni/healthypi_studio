import 'package:flutter/foundation.dart';

import '../models/filter_models.dart';

/// ECG filter values used by both the live chain and the PDF report.
class EcgFilterSpec {
  const EcgFilterSpec({
    required this.enabled,
    this.highPassHz,
    this.lowPassHz,
    this.notchEnabled = false,
    this.mainsHz = 50,
  });

  final bool enabled;
  final double? highPassHz;
  final double? lowPassHz;
  final bool notchEnabled;
  final int mainsHz;

  EcgFilterSpec withMains(int hz) => EcgFilterSpec(
        enabled: enabled,
        highPassHz: highPassHz,
        lowPassHz: lowPassHz,
        notchEnabled: notchEnabled,
        mainsHz: hz,
      );

  /// Offline designs, skipping any stage that is invalid at this rate.
  List<FilterDesign> designsFor(double samplingRate) {
    if (!enabled) return const [];
    final designs = <FilterDesign>[];

    if (highPassHz != null && highPassHz! > 0) {
      final design = FilterDesign(
        type: FilterType.highpass,
        cutoffLow: highPassHz!,
        order: 4,
        samplingRate: samplingRate,
      );
      if (design.validate() == null) designs.add(design);
    }
    if (lowPassHz != null && lowPassHz! > 0) {
      final design = FilterDesign(
        type: FilterType.lowpass,
        cutoffLow: lowPassHz!,
        order: 4,
        samplingRate: samplingRate,
      );
      if (design.validate() == null) designs.add(design);
    }
    if (notchEnabled) {
      final design = FilterDesign(
        type: FilterType.notch,
        cutoffLow: mainsHz.toDouble(),
        order: 2,
        samplingRate: samplingRate,
        qFactor: 30,
      );
      if (design.validate() == null) designs.add(design);
    }
    return designs;
  }

  String get label {
    if (!enabled) return 'None';
    final parts = <String>[];
    if (highPassHz != null && lowPassHz != null) {
      parts.add('${_n(highPassHz!)}–${_n(lowPassHz!)} Hz');
    } else if (highPassHz != null) {
      parts.add('${_n(highPassHz!)} Hz HP');
    } else if (lowPassHz != null) {
      parts.add('${_n(lowPassHz!)} Hz LP');
    }
    if (notchEnabled) parts.add('$mainsHz Hz notch');
    return parts.isEmpty ? 'None' : parts.join(' + ');
  }

  static String _n(double value) =>
      value >= 10 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
}

/// Shared ECG filter selection, updated by the Filters screen and read by
/// the report export.
class FilterChainController extends ChangeNotifier {
  EcgFilterSpec _ecg = const EcgFilterSpec(
    enabled: true,
    highPassHz: 0.5,
    lowPassHz: 40,
    notchEnabled: true,
  );

  EcgFilterSpec get ecg => _ecg;

  EcgFilterSpec ecgForMains(int mainsHz) => _ecg.withMains(mainsHz);

  void setEcg(EcgFilterSpec spec) {
    _ecg = spec;
    notifyListeners();
  }
}
