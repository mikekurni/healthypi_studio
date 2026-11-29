import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/controllers/channel_controller.dart';
import 'package:healthypi_studio/models/filter_models.dart';
import 'package:healthypi_studio/models/waveform_models.dart';
import 'package:healthypi_studio/services/filter_integration_service.dart';

class _Bridge {
  Map<String, double>? last;

  void onDataAdded(Map<String, double> values) => last = Map.of(values);
}

void main() {
  test('display filters do not change the recorded samples', () {
    final filters = FilterIntegrationService(filteringEnabled: true)
      ..setChannelChain('ecg1', [
        const FilterDesign(
          type: FilterType.lowpass,
          cutoffLow: 40,
          order: 4,
          samplingRate: 500,
        ),
      ]);
    final controller = ChannelController(
      initialChannels: [
        ChannelConfiguration(id: 'ecg1', label: 'Lead I', unit: 'mV'),
      ],
      filterService: filters,
    );
    final bridge = _Bridge();
    controller.setRecordingBridge(bridge);
    controller.addDataPointsSync({'ecg1': 1.0});

    expect(bridge.last?['ecg1'], 1.0);
  });
}
