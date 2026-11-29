import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/models/filter_models.dart';
import 'package:healthypi_studio/services/filter_chain_controller.dart';

void main() {
  test('default ECG chain is 0.5-40 Hz plus mains notch', () {
    final controller = FilterChainController();
    final spec = controller.ecgForMains(50);
    final designs = spec.designsFor(500);

    expect(spec.label, '0.5–40 Hz + 50 Hz notch');
    expect(designs.length, 3);
    expect(designs[0].type, FilterType.highpass);
    expect(designs[0].cutoffLow, 0.5);
    expect(designs[1].type, FilterType.lowpass);
    expect(designs[1].cutoffLow, 40);
    expect(designs[2].type, FilterType.notch);
    expect(designs[2].cutoffLow, 50);
  });

  test('mains frequency changes the notch label', () {
    final spec = FilterChainController().ecgForMains(60);
    expect(spec.label, '0.5–40 Hz + 60 Hz notch');
  });

  test('disabled filter has no designs and says None', () {
    final spec = const EcgFilterSpec(enabled: false, highPassHz: 0.5, lowPassHz: 40);
    expect(spec.designsFor(500), isEmpty);
    expect(spec.label, 'None');
  });

  test('invalid stages for a low sample rate are skipped', () {
    final spec = const EcgFilterSpec(
      enabled: true,
      highPassHz: 0.5,
      lowPassHz: 40,
      notchEnabled: true,
    );
    final designs = spec.designsFor(50);
    expect(designs.length, 1);
    expect(designs.single.type, FilterType.highpass);
  });
}
