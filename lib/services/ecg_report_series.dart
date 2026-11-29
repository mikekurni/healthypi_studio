import 'ecg_leads.dart';
import 'ecg_report_baseline.dart';
import 'ecg_report_gaps.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_reader.dart';

/// One lead prepared for the report.
class EcgReportLeadSeries {
  const EcgReportLeadSeries({
    required this.lead,
    required this.samplesMv,
    required this.available,
  });

  final EcgLead lead;

  /// Samples aligned to [EcgReportSeries.timesSeconds].
  ///
  /// Empty when the lead is unavailable. A gap is a NaN sample, not a dropped
  /// index, so time stays aligned.
  final List<double> samplesMv;

  final bool available;
}

/// All twelve leads for one report window.
class EcgReportSeries {
  const EcgReportSeries({
    required this.timesSeconds,
    required this.leads,
    required this.gapScan,
  });

  final List<double> timesSeconds;
  final Map<EcgLead, EcgReportLeadSeries> leads;
  final EcgReportGapScan gapScan;

  EcgReportLeadSeries lead(EcgLead lead) => leads[lead]!;

  /// Median baseline in mV for [lead] inside one cell's time window.
  double baselineMv(
    EcgLead lead, {
    required double startSeconds,
    required double endSeconds,
  }) =>
      ecgReportCellBaselineMv(
        samplesMv: this.lead(lead).samplesMv,
        timesSeconds: timesSeconds,
        startSeconds: startSeconds,
        endSeconds: endSeconds,
      );

  Iterable<EcgLead> get missingLeads =>
      leads.values.where((series) => !series.available).map((series) => series.lead);
}

/// Builds the report lead series from the recorded channels.
///
/// I, II, and V1 are recorded. III, aVR, aVL, and aVF are computed from I and
/// II. V2-V6 are marked unavailable and left for the renderer to draw flat.
EcgReportSeries buildEcgReportSeries(EcgReportWindow window) {
  final count = window.timesSeconds.length;
  final leadI = _aligned(window.samplesByChannel[EcgLead.i.channelId], count);
  final leadII = _aligned(window.samplesByChannel[EcgLead.ii.channelId], count);
  final leadV1 = _aligned(window.samplesByChannel[EcgLead.v1.channelId], count);
  final computed = _computeLimbLeads(leadI, leadII, count);

  final samplesByLead = <EcgLead, List<double>>{
    EcgLead.i: leadI,
    EcgLead.ii: leadII,
    EcgLead.v1: leadV1,
    EcgLead.iii: computed['lead_iii'] ?? const [],
    EcgLead.avr: computed['avr'] ?? const [],
    EcgLead.avl: computed['avl'] ?? const [],
    EcgLead.avf: computed['avf'] ?? const [],
  };

  final leads = <EcgLead, EcgReportLeadSeries>{};
  for (final lead in EcgLead.values) {
    final samples = samplesByLead[lead] ?? const <double>[];
    final available = lead.isAvailable && _hasFinite(samples);
    leads[lead] = EcgReportLeadSeries(
      lead: lead,
      samplesMv: available ? samples : const [],
      available: available,
    );
  }

  return EcgReportSeries(
    timesSeconds: window.timesSeconds,
    leads: leads,
    gapScan: detectEcgReportGaps(window.timesSeconds),
  );
}

List<double> _aligned(List<double>? source, int count) {
  if (source == null || source.isEmpty || count == 0) return const [];
  if (source.length == count) return source;
  return [
    for (var i = 0; i < count; i++)
      i < source.length ? source[i] : double.nan,
  ];
}

Map<String, List<double>> _computeLimbLeads(
  List<double> leadI,
  List<double> leadII,
  int count,
) {
  if (leadI.isEmpty || leadII.isEmpty || count == 0) {
    return const <String, List<double>>{};
  }

  final limit = leadI.length < leadII.length ? leadI.length : leadII.length;
  final leadIII = List<double>.filled(count, double.nan);
  final avr = List<double>.filled(count, double.nan);
  final avl = List<double>.filled(count, double.nan);
  final avf = List<double>.filled(count, double.nan);

  for (var i = 0; i < limit; i++) {
    final iValue = leadI[i];
    final iiValue = leadII[i];
    if (!iValue.isFinite || !iiValue.isFinite) continue;
    final derived = deriveLimbLeads(iValue, iiValue);
    leadIII[i] = derived['lead_iii']!;
    avr[i] = derived['avr']!;
    avl[i] = derived['avl']!;
    avf[i] = derived['avf']!;
  }

  return {
    'lead_iii': leadIII,
    'avr': avr,
    'avl': avl,
    'avf': avf,
  };
}

bool _hasFinite(List<double> values) => values.any((value) => value.isFinite);
