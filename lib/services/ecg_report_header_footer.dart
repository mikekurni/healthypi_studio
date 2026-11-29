import 'package:pdf/widgets.dart' as pw;

import 'ecg_report_summary_page.dart';

/// One label/value row in the report header.
class EcgReportHeaderRow {
  const EcgReportHeaderRow({required this.label, required this.value});

  final String label;
  final String value;
}

/// One titled block in the report header.
class EcgReportHeaderBlock {
  const EcgReportHeaderBlock({required this.title, required this.rows});

  final String title;
  final List<EcgReportHeaderRow> rows;
}

/// Header contents. Measurements stay `--` until they are actually measured.
List<EcgReportHeaderBlock> ecgReportHeaderBlocks(EcgReportSummary summary) => [
      EcgReportHeaderBlock(
        title: 'Patient Details',
        rows: [
          EcgReportHeaderRow(
            label: 'Name',
            value: ecgReportValue(summary.patientName),
          ),
          EcgReportHeaderRow(
            label: 'ID',
            value: ecgReportValue(summary.patientId),
          ),
          EcgReportHeaderRow(
            label: 'Age',
            value: summary.age?.toString() ?? '--',
          ),
          EcgReportHeaderRow(
            label: 'Gender',
            value: ecgReportValue(summary.gender),
          ),
          EcgReportHeaderRow(
            label: 'Height',
            value: ecgReportValue(summary.height),
          ),
          EcgReportHeaderRow(
            label: 'Weight',
            value: ecgReportValue(summary.weight),
          ),
        ],
      ),
      EcgReportHeaderBlock(
        title: 'Recording Details',
        rows: [
          EcgReportHeaderRow(
            label: 'Recorded',
            value: ecgReportFormatDateTime(summary.recordedAt),
          ),
          EcgReportHeaderRow(
            label: 'Device',
            value: ecgReportValue(summary.deviceName),
          ),
          EcgReportHeaderRow(
            label: 'Location',
            value: ecgReportValue(summary.location),
          ),
        ],
      ),
      EcgReportHeaderBlock(
        title: 'Measurements',
        rows: [
          EcgReportHeaderRow(
            label: 'Heart rate',
            value: summary.heartRateBpm == null
                ? '--'
                : '${summary.heartRateBpm} bpm',
          ),
          const EcgReportHeaderRow(label: 'PR', value: '--'),
          const EcgReportHeaderRow(label: 'QRS', value: '--'),
          const EcgReportHeaderRow(label: 'QT/QTc', value: '--'),
          const EcgReportHeaderRow(label: 'Axis', value: '--'),
        ],
      ),
      EcgReportHeaderBlock(
        title: 'Interpretation (device AI)',
        rows: [
          EcgReportHeaderRow(
            label: 'Notes',
            value: ecgReportValue(summary.interpretation),
          ),
        ],
      ),
      EcgReportHeaderBlock(
        title: 'Comments',
        rows: [
          EcgReportHeaderRow(
            label: 'Notes',
            value: ecgReportValue(summary.comments),
          ),
        ],
      ),
    ];

/// Header with the report title and five blocks.
pw.Widget ecgReportHeader({
  required EcgReportSummary summary,
  required String title,
  required pw.Font font,
}) {
  final blocks = ecgReportHeaderBlocks(summary);
  const flex = [3, 2, 2, 2, 2];

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Text(
        title,
        style: pw.TextStyle(
          font: font,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 3),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) pw.SizedBox(width: 6),
            pw.Expanded(
              flex: flex[i],
              child: _headerBlock(font, blocks[i]),
            ),
          ],
        ],
      ),
    ],
  );
}

pw.Widget _headerBlock(pw.Font font, EcgReportHeaderBlock block) {
  final wraps = block.title.startsWith('Interpretation') ||
      block.title == 'Comments' ||
      block.title == 'Recording Details';
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        block.title,
        style: pw.TextStyle(
          font: font,
          fontSize: 7,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 2),
      for (final row in block.rows)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 1),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 52,
                child: pw.Text(
                  row.label,
                  style: pw.TextStyle(font: font, fontSize: 6.5),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  row.value,
                  style: pw.TextStyle(font: font, fontSize: 6.5),
                  maxLines: wraps ? 8 : 1,
                  overflow: pw.TextOverflow.clip,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Footer text for one page.
class EcgReportFooterContent {
  const EcgReportFooterContent({
    required this.scale,
    required this.filter,
    required this.review,
    required this.page,
    required this.printed,
  });

  final String scale;
  final String filter;
  final String review;
  final String page;
  final String printed;
}

/// Footer contents with real speed, gain, filter, page number, and print date.
EcgReportFooterContent ecgReportFooterContent({
  required EcgReportSummary summary,
  required int pageNumber,
  required int pageCount,
  required DateTime printedAt,
  String appVersion = '',
}) =>
    EcgReportFooterContent(
      scale: 'Scale: ${ecgReportFormatNumber(summary.paperSpeedMmPerSec)} mm/s  '
          '${ecgReportFormatNumber(summary.gainMmPerMv)} mm/mV  5 mm/sqr.',
      filter: 'Filter: ${ecgReportValue(summary.filterDescription)}',
      review: 'Data must be reviewed by a qualified physician.',
      page: 'Page $pageNumber of $pageCount',
      printed: 'Printed ${_dateOnly(printedAt)} · PortaStudio'
          '${appVersion.isEmpty ? '' : ' $appVersion'}',
    );

/// Footer with scale and filter on the left, review notice in the centre,
/// page number and print date on the right.
pw.Widget ecgReportFooter({
  required EcgReportFooterContent content,
  required pw.Font font,
}) {
  pw.TextStyle style() => pw.TextStyle(font: font, fontSize: 6.5);

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        flex: 3,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(content.scale, style: style()),
            pw.Text(content.filter, style: style()),
          ],
        ),
      ),
      pw.Expanded(
        flex: 3,
        child: pw.Text(
          content.review,
          style: style(),
          textAlign: pw.TextAlign.center,
        ),
      ),
      pw.Expanded(
        flex: 3,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(content.page, style: style()),
            pw.Text(content.printed, style: style()),
          ],
        ),
      ),
    ],
  );
}

String _dateOnly(DateTime value) {
  String two(int number) => number.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)}';
}
