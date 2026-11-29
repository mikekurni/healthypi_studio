import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/utils/measurement_units.dart';

void main() {
  test('metric values stay metric', () {
    expect(heightCmFromInput(161, metric: true), 161);
    expect(weightKgFromInput(39, metric: true), 39);
    expect(formatHeight(161, metric: true), '161 cm');
    expect(formatWeight(39, metric: true), '39 kg');
  });

  test('imperial input converts to canonical metric', () {
    expect(heightCmFromInput(63.4, metric: false), closeTo(161.036, 0.01));
    expect(weightKgFromInput(86, metric: false), closeTo(39.009, 0.01));
  });

  test('canonical metric formats as feet and inches', () {
    expect(formatHeight(161, metric: false), '5 ft 3.4 in');
    expect(formatWeight(39, metric: false), '86 lb');
  });

  test('empty or invalid values become --', () {
    expect(formatHeight(null, metric: true), '--');
    expect(formatWeight(0, metric: true), '--');
    expect(heightCmFromInput(null, metric: true), isNull);
    expect(heightCmFromInput(-1, metric: true), isNull);
    expect(weightKgFromInput(double.nan, metric: true), isNull);
  });

  test('input values follow the selected unit', () {
    expect(heightInputValue(161, metric: true), '161');
    expect(heightInputValue(161, metric: false), '63.4');
    expect(weightInputValue(39, metric: true), '39');
    expect(weightInputValue(39, metric: false), '86');
  });
}
