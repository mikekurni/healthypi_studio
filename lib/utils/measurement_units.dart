/// Height and weight conversions for the Sessions settings and report.
library;

const double cmPerInch = 2.54;
const double kgPerPound = 0.45359237;
const double poundsPerKg = 2.2046226218;

double? heightCmFromInput(double? value, {required bool metric}) {
  if (value == null || !value.isFinite || value <= 0) return null;
  return metric ? value : value * cmPerInch;
}

double? weightKgFromInput(double? value, {required bool metric}) {
  if (value == null || !value.isFinite || value <= 0) return null;
  return metric ? value : value * kgPerPound;
}

double? heightDisplayValue(double? cm, {required bool metric}) {
  if (cm == null || !cm.isFinite || cm <= 0) return null;
  return metric ? cm : cm / cmPerInch;
}

double? weightDisplayValue(double? kg, {required bool metric}) {
  if (kg == null || !kg.isFinite || kg <= 0) return null;
  return metric ? kg : kg * poundsPerKg;
}

String heightInputValue(double? cm, {required bool metric}) {
  final value = heightDisplayValue(cm, metric: metric);
  return value == null ? '' : _number(value);
}

String weightInputValue(double? kg, {required bool metric}) {
  final value = weightDisplayValue(kg, metric: metric);
  return value == null ? '' : _number(value);
}

String formatHeight(double? cm, {required bool metric}) {
  if (cm == null || !cm.isFinite || cm <= 0) return '--';
  if (metric) return '${_number(cm)} cm';

  final totalInches = cm / cmPerInch;
  final feet = totalInches ~/ 12;
  final inches = totalInches - feet * 12;
  if (inches.abs() < 0.05) return '$feet ft';
  return '$feet ft ${_number(inches)} in';
}

String formatWeight(double? kg, {required bool metric}) {
  if (kg == null || !kg.isFinite || kg <= 0) return '--';
  return metric
      ? '${_number(kg)} kg'
      : '${_number(kg * poundsPerKg)} lb';
}

String _number(double value) {
  if ((value - value.roundToDouble()).abs() < 0.05) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}
