import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/filter_models.dart';
import 'package:healthypi_studio/services/filter_integration_service.dart';

void main() {
  test('channel chain applies high-pass and low-pass in order', () {
    final service = FilterIntegrationService(filteringEnabled: true);
    service.setChannelChain('ecg2', [
      const FilterDesign(
        type: FilterType.highpass,
        cutoffLow: 0.5,
        order: 4,
        samplingRate: 500,
      ),
      const FilterDesign(
        type: FilterType.lowpass,
        cutoffLow: 40,
        order: 4,
        samplingRate: 500,
      ),
    ]);

    expect(service.getFilterDesigns('ecg2').length, 2);
    expect(service.getFilterInfo('ecg2'), contains('→'));

    final input = [
      for (var i = 0; i < 5000; i++) math.sin(2 * math.pi * 60 * i / 500),
    ];
    final output = service.processSamples('ecg2', input);
    final range = output.reduce(math.max) - output.reduce(math.min);

    expect(range, lessThan(1.0));
  });

  test('removing a channel chain clears every stage', () {
    final service = FilterIntegrationService(filteringEnabled: true)
      ..setChannelChain('ecg1', [
        const FilterDesign(
          type: FilterType.lowpass,
          cutoffLow: 40,
          order: 4,
          samplingRate: 500,
        ),
      ]);

    expect(service.hasActiveFilter('ecg1'), isTrue);
    service.removeFilterFromChannel('ecg1');
    expect(service.hasActiveFilter('ecg1'), isFalse);
    expect(service.getFilterDesigns('ecg1'), isEmpty);
  });
}
