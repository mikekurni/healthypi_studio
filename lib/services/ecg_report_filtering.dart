import '../models/filter_models.dart';
import 'digital_filter.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_series.dart';

/// Applies the ECG report filter chain to every available lead.
///
/// Zero-phase filtering keeps the QRS and T positions aligned with the raw
/// trace. Leads with non-finite samples are left alone rather than corrupting
/// the rest of the chain.
EcgReportSeries applyEcgReportFilter(
  EcgReportSeries series, {
  required List<FilterDesign> designs,
}) {
  if (designs.isEmpty) return series;

  final leads = <EcgLead, EcgReportLeadSeries>{};
  for (final entry in series.leads.entries) {
    final lead = entry.value;
    if (!lead.available ||
        lead.samplesMv.isEmpty ||
        lead.samplesMv.any((value) => !value.isFinite)) {
      leads[entry.key] = lead;
      continue;
    }

    final filtered = OfflineFilter.applyFilterChain(
      lead.samplesMv,
      designs,
      zeroPhase: true,
    );
    leads[entry.key] = EcgReportLeadSeries(
      lead: lead.lead,
      samplesMv: filtered,
      available: true,
    );
  }

  return EcgReportSeries(
    timesSeconds: series.timesSeconds,
    leads: leads,
    gapScan: series.gapScan,
  );
}
