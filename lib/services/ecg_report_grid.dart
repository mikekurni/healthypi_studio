import 'package:pdf/pdf.dart';

import 'ecg_report_layout.dart';

/// Clinical ECG paper red. Major lines are darker than the 1 mm dots.
final PdfColor ecgReportGridMajorColor = PdfColor.fromHex('#D32F2F');
final PdfColor ecgReportGridMinorColor = PdfColor.fromHex('#EF5350');

/// Grid line and dot positions for one cell.
class EcgReportGridGeometry {
  const EcgReportGridGeometry({
    required this.majorVerticals,
    required this.majorHorizontals,
    required this.minorDots,
  });

  final List<double> majorVerticals;
  final List<double> majorHorizontals;
  final List<PdfPoint> minorDots;
}

/// Builds a 5 mm / 1 mm grid inside [widthPt] x [heightPt].
///
/// Major lines every 5 mm include the cell edges. Minor dots sit at 1 mm
/// intersections inside each 5 mm square, never on a major line.
EcgReportGridGeometry ecgReportGridGeometry(
  double widthPt,
  double heightPt,
) {
  assert(widthPt >= 0);
  assert(heightPt >= 0);

  const eps = 1e-9;
  final largeMm = kEcgReportLargeSquareMm.toInt();
  final smallMm = kEcgReportSmallSquareMm.toInt();
  final mm = kEcgReportMmToPt;

  final majorVerticals = _majorPositions(widthPt, largeMm * mm, eps);
  final majorHorizontals = _majorPositions(heightPt, largeMm * mm, eps);

  final minorDots = <PdfPoint>[];
  for (var x = smallMm; x * mm < widthPt - eps; x += smallMm) {
    if (x % largeMm == 0) continue;
    for (var y = smallMm; y * mm < heightPt - eps; y += smallMm) {
      if (y % largeMm == 0) continue;
      minorDots.add(PdfPoint(x * mm, y * mm));
    }
  }

  return EcgReportGridGeometry(
    majorVerticals: majorVerticals,
    majorHorizontals: majorHorizontals,
    minorDots: minorDots,
  );
}

/// Paints the grid. The same grid is used whether the lead has samples or not.
void paintEcgReportGrid(
  PdfGraphics canvas,
  PdfPoint size, {
  PdfColor? majorColor,
  PdfColor? minorColor,
}) {
  final geometry = ecgReportGridGeometry(size.x, size.y);

  canvas.setFillColor(minorColor ?? ecgReportGridMinorColor);
  for (final dot in geometry.minorDots) {
    canvas.drawEllipse(
      dot.x,
      dot.y,
      kEcgReportGridDotRadiusPt,
      kEcgReportGridDotRadiusPt,
    );
  }
  canvas.fillPath();

  canvas.setStrokeColor(majorColor ?? ecgReportGridMajorColor);
  canvas.setLineWidth(kEcgReportGridLineWidthPt);
  for (final x in geometry.majorVerticals) {
    canvas.drawLine(x, 0, x, size.y);
  }
  for (final y in geometry.majorHorizontals) {
    canvas.drawLine(0, y, size.x, y);
  }
  canvas.strokePath();
}

List<double> _majorPositions(double extentPt, double stepPt, double eps) {
  final positions = <double>[];
  for (var position = 0.0; position <= extentPt + eps; position += stepPt) {
    positions.add(position);
  }
  if (positions.isEmpty || (positions.last - extentPt).abs() > eps) {
    positions.add(extentPt);
  }
  return positions;
}
