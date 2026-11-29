import 'package:flutter_test/flutter_test.dart';
import 'package:healthypi_studio/services/ecg_report_grid.dart';
import 'package:healthypi_studio/services/ecg_report_layout.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  const mm = kEcgReportMmToPt;

  test('10 mm cell has 5 mm major lines and 64 interior dots', () {
    final grid = ecgReportGridGeometry(10 * mm, 10 * mm);

    expect(grid.majorVerticals.length, 3);
    expect(grid.majorVerticals[0], closeTo(0, 1e-9));
    expect(grid.majorVerticals[1], closeTo(5 * mm, 1e-9));
    expect(grid.majorVerticals[2], closeTo(10 * mm, 1e-9));
    expect(grid.majorHorizontals.length, 3);
    expect(grid.minorDots.length, 64);
  });

  test('dots sit on the 1 mm lattice and never on a 5 mm line', () {
    final grid = ecgReportGridGeometry(10 * mm, 10 * mm);

    for (final dot in grid.minorDots) {
      final x = (dot.x / mm).round();
      final y = (dot.y / mm).round();
      expect(x % 5, isNot(0));
      expect(y % 5, isNot(0));
      expect(dot.x, closeTo(x * mm, 1e-9));
      expect(dot.y, closeTo(y * mm, 1e-9));
      expect(dot.x, greaterThan(0));
      expect(dot.y, greaterThan(0));
      expect(dot.x, lessThan(10 * mm));
      expect(dot.y, lessThan(10 * mm));
    }
  });

  test('non-multiple cell size gets a closing major line', () {
    final grid = ecgReportGridGeometry(12 * mm, 10 * mm);

    expect(grid.majorVerticals.last, closeTo(12 * mm, 1e-9));
    expect(grid.majorHorizontals.last, closeTo(10 * mm, 1e-9));
  });

  test('50 mm by 10 mm cell has 320 dots', () {
    final grid = ecgReportGridGeometry(50 * mm, 10 * mm);

    expect(grid.minorDots.length, 320);
  });

  test('zero-size cell has only the origin lines and no dots', () {
    final grid = ecgReportGridGeometry(0, 0);

    expect(grid.majorVerticals, [0]);
    expect(grid.majorHorizontals, [0]);
    expect(grid.minorDots, isEmpty);
  });

  test('grid colours are red', () {
    for (final color in [ecgReportGridMajorColor, ecgReportGridMinorColor]) {
      expect(color.red, greaterThan(0.6));
      expect(color.green, lessThan(0.4));
      expect(color.blue, lessThan(0.4));
    }
  });

  test('grid paints into a PDF page', () async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat(200, 200),
      build: (context) => pw.CustomPaint(
        size: PdfPoint(62.5 * mm, 39 * mm),
        painter: (canvas, size) => paintEcgReportGrid(canvas, size),
      ),
    ));

    final bytes = await doc.save();
    expect(bytes.length, greaterThan(0));
  });
}
