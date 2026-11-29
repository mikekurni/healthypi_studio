import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_header_footer.dart';
import 'ecg_report_layout.dart';
import 'ecg_report_page_3x4.dart';
import 'ecg_report_page_6x1.dart';
import 'ecg_report_series.dart';
import 'ecg_report_summary_page.dart';

/// Report page formats in pack order.
enum EcgReportPageKind {
  threeByFour('3x4 Simultaneous ECG Report'),
  sixByOneLimb('6x1 Limb Leads ECG Report'),
  sixByOneChest('6x1 Chest Leads ECG Report'),
  summary('ECG Report Summary');

  const EcgReportPageKind(this.title);

  final String title;
}

/// One page in the report pack, with its time window and page number.
class EcgReportPageSpec {
  const EcgReportPageSpec({
    required this.kind,
    required this.pageNumber,
    required this.pageCount,
    required this.startSeconds,
    required this.endSeconds,
  });

  final EcgReportPageKind kind;
  final int pageNumber;
  final int pageCount;
  final double startSeconds;
  final double endSeconds;

  bool get isSummary => kind == EcgReportPageKind.summary;
}

/// Splits the report window into pages for the current paper speed.
///
/// A 10 s recording is one page per format at 25 mm/s and two pages per
/// format at 50 mm/s. The summary page is always last.
List<EcgReportPageSpec> ecgReportPageSpecs({
  required double windowSeconds,
  required double speedMmPerSec,
}) {
  assert(windowSeconds >= 0);
  final pageSeconds = ecgReportPageSeconds(speedMmPerSec);
  final timedPages = windowSeconds <= 0
      ? 1
      : (windowSeconds / pageSeconds).ceil();
  final total = timedPages * 3 + 1;
  final specs = <EcgReportPageSpec>[];
  var pageNumber = 1;

  for (final kind in [
    EcgReportPageKind.threeByFour,
    EcgReportPageKind.sixByOneLimb,
    EcgReportPageKind.sixByOneChest,
  ]) {
    for (var i = 0; i < timedPages; i++) {
      final start = i * pageSeconds;
      specs.add(EcgReportPageSpec(
        kind: kind,
        pageNumber: pageNumber++,
        pageCount: total,
        startSeconds: start,
        endSeconds: start + pageSeconds,
      ));
    }
  }

  specs.add(EcgReportPageSpec(
    kind: EcgReportPageKind.summary,
    pageNumber: pageNumber,
    pageCount: total,
    startSeconds: 0,
    endSeconds: 0,
  ));
  return specs;
}

/// Builds the full report pack: 3x4, 6x1 limb, 6x1 chest, then summary.
pw.Document buildEcgReportDocument({
  required EcgReportSeries series,
  required EcgReportSummary summary,
  required pw.Font font,
  required double speedMmPerSec,
  required double gainMmPerMv,
  DateTime? printedAt,
  String appVersion = '',
}) {
  final specs = ecgReportPageSpecs(
    windowSeconds: summary.reportWindowSeconds,
    speedMmPerSec: speedMmPerSec,
  );
  final printed = printedAt ?? DateTime.now();
  final doc = pw.Document();

  for (final spec in specs) {
    final footer = ecgReportFooter(
      content: ecgReportFooterContent(
        summary: summary,
        pageNumber: spec.pageNumber,
        pageCount: spec.pageCount,
        printedAt: printed,
        appVersion: appVersion,
      ),
      font: font,
    );
    final header = spec.isSummary
        ? null
        : ecgReportHeader(
            summary: summary,
            title: spec.kind.title,
            font: font,
          );

    doc.addPage(switch (spec.kind) {
      EcgReportPageKind.threeByFour => ecgReport3x4Page(
          series: series,
          font: font,
          speedMmPerSec: speedMmPerSec,
          gainMmPerMv: gainMmPerMv,
          pageStartSeconds: spec.startSeconds,
          header: header,
          footer: footer,
        ),
      EcgReportPageKind.sixByOneLimb => ecgReport6x1LimbPage(
          series: series,
          font: font,
          speedMmPerSec: speedMmPerSec,
          gainMmPerMv: gainMmPerMv,
          pageStartSeconds: spec.startSeconds,
          header: header,
          footer: footer,
        ),
      EcgReportPageKind.sixByOneChest => ecgReport6x1ChestPage(
          series: series,
          font: font,
          speedMmPerSec: speedMmPerSec,
          gainMmPerMv: gainMmPerMv,
          pageStartSeconds: spec.startSeconds,
          header: header,
          footer: footer,
        ),
      EcgReportPageKind.summary => ecgReportSummaryPage(
          summary: summary,
          font: font,
          footer: footer,
        ),
    });
  }

  return doc;
}
