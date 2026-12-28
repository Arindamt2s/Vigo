import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:vigo/Storage/inspectionFiles.dart';
import 'package:vigo/Inspections/Food/Model/foodChecklistModel.dart';
import 'package:vigo/Inspections/Food/Model/foodFormat.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';

/// "Retail Food Establishment Inspection Report" as a PDF.
abstract final class FoodReportPdf {
  static const _marks = ['IN', 'OUT', 'NA', 'NO', 'COS', 'R'];
  static const _logo = 'assets/images/logo.png';
  static const _line = pw.BorderSide(width: 0.5);
  static const _grey = PdfColors.grey300;

  static Future<Uint8List> build({
    required FoodInspectionModel inspection,
    required List<FoodSectionNode> sections,
    required Map<int, FoodItemAnswer> answers,
    required List<FoodTemperatureEntry> temperatures,
  }) async {
    Future<Uint8List> create({required bool withLogo}) => _create(
          inspection: inspection,
          sections: sections,
          answers: answers,
          temperatures: temperatures,
          withLogo: withLogo,
        );
    try {
      return await create(withLogo: true);
    } catch (e, stackTrace) {
      // Some logo files can't be used in a PDF, so try once without it.
      debugPrint('PDF error, trying without the logo: $e\n$stackTrace');
      return create(withLogo: false);
    }
  }

  static Future<Uint8List> _create({
    required FoodInspectionModel inspection,
    required List<FoodSectionNode> sections,
    required Map<int, FoodItemAnswer> answers,
    required List<FoodTemperatureEntry> temperatures,
    required bool withLogo,
  }) async {
    final logo = withLogo ? await _loadLogo() : null;
    final picSignature =
        _image(await InspectionFiles.read(inspection.picSignature));
    final inspectorSignature =
        _image(await InspectionFiles.read(inspection.inspectorSignature));

    // Item > its photos, in checklist order.
    final photos = <FoodItemModel, List<pw.ImageProvider>>{};
    for (final item in sections.expand((section) => section.items)) {
      for (final path in answers[item.id]?.photos ?? const <String>[]) {
        final image = _image(await InspectionFiles.read(path));
        if (image != null) photos.putIfAbsent(item, () => []).add(image);
      }
    }

    final document = pw.Document(title: 'Food Establishment Inspection Report');
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(24),
        maxPages: 200,
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: _text('Page ${context.pageNumber} of ${context.pagesCount}'),
        ),
        build: (_) => [
          _header(inspection, answers, logo),
          _details(inspection),
          pw.SizedBox(height: 10),
          _legend(),
          for (final section in sections) ...[
            _band(section.section.name),
            _checklist(section, answers),
          ],
          _signatures(inspection, picSignature, inspectorSignature),
          pw.SizedBox(height: 14),
          _text('Comment:', bold: true, size: 10),
          pw.SizedBox(height: 4),
          _text(inspection.comments, size: 9),
          pw.SizedBox(height: 10),
          _band('Food Code Observations', bold: true),
          _observations(sections, answers),
          _band('TEMPERATURE OBSERVATIONS', bold: true),
          _temperatures(temperatures),
          if (photos.isNotEmpty) ..._photos(photos),
        ],
      ),
    );

    // document.save() starts a second isolate, which can fail in some debug
    // builds with "String is not a subtype of type Uri". write() makes the
    // same PDF without a second isolate.
    final output = PdfStream();
    await document.write(output, enableEventLoopBalancing: true);
    return output.output();
  }

  // ---------------- Small parts ----------------

  /// The built-in PDF font knows only Latin letters. The iPhone keyboard
  /// types curly quotes and long dashes, so change those to plain ones.
  static String _safe(String text) {
    final plain = text
        .replaceAll(RegExp('[\u2018\u2019]'), "'")
        .replaceAll(RegExp('[\u201C\u201D]'), '"')
        .replaceAll(RegExp('[\u2013\u2014]'), '-')
        .replaceAll('\u2026', '...')
        .replaceAll('\t', ' ');
    return String.fromCharCodes(
      plain.runes.map((rune) => rune <= 0xFF ? rune : 0x3F),
    );
  }

  static pw.Widget _text(String text, {bool bold = false, double size = 8}) {
    return pw.Text(
      _safe(text),
      style: pw.TextStyle(
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    );
  }

  static pw.Widget _cell(
    pw.Widget child, {
    PdfColor? color,
    pw.Alignment alignment = pw.Alignment.centerLeft,
    double? width,
    double? height,
  }) {
    return pw.Container(
      width: width,
      height: height,
      alignment: alignment,
      padding: const pw.EdgeInsets.all(3),
      decoration: pw.BoxDecoration(
        color: color,
        border: pw.Border.all(width: 0.5),
      ),
      child: child,
    );
  }

  static pw.Widget _textCell(String text, {bool bold = false}) =>
      _cell(_text(text, bold: bold));

  /// Grey line with a title in the middle.
  static pw.Widget _band(String title, {bool bold = false}) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(4),
        decoration: pw.BoxDecoration(
          color: _grey,
          border: pw.Border.all(width: 0.5),
        ),
        child: pw.Center(
          child: _text(title, bold: bold, size: bold ? 10 : 8),
        ),
      );

  static Future<pw.ImageProvider?> _loadLogo() async {
    try {
      final data = await rootBundle.load(_logo);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (e) {
      debugPrint('PDF logo not found: $e');
      return null;
    }
  }

  static pw.ImageProvider? _image(Uint8List? bytes) {
    if (bytes == null) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (e) {
      debugPrint('PDF image skipped: $e');
      return null;
    }
  }

  // ---------------- Header ----------------

  static pw.Widget _header(
    FoodInspectionModel i,
    Map<int, FoodItemAnswer> answers,
    pw.ImageProvider? logo,
  ) {
    final violations = answers.values.where((a) => a.result == 'OUT').length;
    final repeats = answers.values.where((a) => a.repeat).length;
    String time(String value) => value.isEmpty ? '' : '$value:00';

    // Page width 612 - margins 48 = 564
    pw.Widget row(String left, String right) => pw.Row(
          children: [
            _cell(_text(left), width: 170, height: 30),
            _cell(_text(right), width: 84, height: 30),
          ],
        );

    return pw.Row(
      children: [
        _cell(
          pw.Row(
            children: [
              if (logo != null)
                pw.Image(logo, width: 62, height: 62, fit: pw.BoxFit.contain),
              pw.SizedBox(width: 14),
              pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final line in const [
                    'RETAIL FOOD ESTABLISHMENT INSPECTION REPORT',
                    'State Form 57480 (R / 3/25)',
                    'INDIANA DEPARTMENT OF HEALTH',
                    'FOOD PROTECTION DIVISION',
                  ])
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: _text(line, bold: true, size: 7.5),
                    ),
                ],
              ),
            ],
          ),
          width: 310,
          height: 90,
        ),
        pw.Column(
          children: [
            row(
              // The form has no release date yet, so it stays empty.
              'Release Date:',
              'Date: ${FoodFormat.date(i.inspectionDate)}',
            ),
            row(
              'No. of Risk Factor/Intervention Violations: $violations',
              'Time Out: ${time(i.timeOut)}',
            ),
            row(
              'No. of Repeat Risk Factor/Intervention Violations: $repeats',
              'Time In: ${time(i.timeIn)}',
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _details(FoodInspectionModel i) {
    final cityState =
        [i.city, i.state].where((part) => part.isNotEmpty).join(' / ');

    pw.TableRow row(List<String> texts) => pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.full,
          children: [for (final text in texts) _textCell(text)],
        );

    return pw.Table(
      columnWidths: const {
        0: pw.FixedColumnWidth(120),
        1: pw.FixedColumnWidth(95),
        2: pw.FixedColumnWidth(95),
        3: pw.FixedColumnWidth(170),
        4: pw.FixedColumnWidth(84),
      },
      children: [
        row([
          'Establishment: ${i.businessName}',
          'Address: ${i.address}',
          'City/State: $cityState',
          'Zip: ${i.zip}',
          'Phone: ${i.phone}',
        ]),
        row([
          'License/Permit #: ${i.permitNumber}',
          'Permit Holder: ${i.permitHolder}',
          'Purpose of Inspection: ${i.purposeName}',
          'Est. Type: Retail Food',
          'Risk Category: ${i.risk}',
        ]),
      ],
    );
  }

  static pw.Widget _legend() {
    const meanings = {
      'IN': 'in compliance',
      'OUT': 'out of compliance',
      'N/O': 'not observed',
      'N/A': 'not applicable',
      'COS': 'corrected on site during inspection',
      'R': 'repeat violation',
    };
    final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(4),
      decoration: pw.BoxDecoration(
        color: _grey,
        border: pw.Border.all(width: 0.5),
      ),
      child: pw.Center(
        child: pw.RichText(
          textAlign: pw.TextAlign.center,
          text: pw.TextSpan(
            style: const pw.TextStyle(fontSize: 8),
            children: [
              for (final entry in meanings.entries) ...[
                pw.TextSpan(text: entry.key, style: bold),
                pw.TextSpan(text: ' = ${entry.value}  '),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Checklist, two columns ----------------

  static pw.Widget _checklist(
    FoodSectionNode section,
    Map<int, FoodItemAnswer> answers,
  ) {
    // Each row is a sub-section title (String) or an item.
    final rows = <Object>[
      for (final part in section.parts) ...[part.part.name, ...part.items],
    ];

    // Half on each side. A title never ends the left side.
    var half = (rows.length / 2).ceil();
    if (rows[half - 1] is String) half++;
    final left = rows.sublist(0, half);
    final right = rows.sublist(half);

    // One side: 16 + 145 + 116 = 277. Two sides and the gap: 564.
    const side = [16.0, 145.0, 18.0, 24.0, 18.0, 18.0, 24.0, 14.0];
    final widths = [...side, 10.0, ...side];

    List<pw.Widget> cells(List<Object> rows, int index) => index < rows.length
        ? _checklistCells(rows[index], answers)
        : [for (final _ in side) pw.SizedBox()];

    return pw.Table(
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      columnWidths: {
        for (final (index, width) in widths.indexed)
          index: pw.FixedColumnWidth(width),
      },
      children: [
        pw.TableRow(
          repeat: true,
          children: [..._titleCells(), pw.SizedBox(), ..._titleCells()],
        ),
        for (var index = 0; index < half; index++)
          pw.TableRow(
            children: [
              ...cells(left, index),
              pw.SizedBox(),
              ...cells(right, index),
            ],
          ),
      ],
    );
  }

  static List<pw.Widget> _titleCells() => [
        _cell(pw.SizedBox()),
        _textCell('Compliance Status'),
        for (final mark in _marks)
          _cell(_text(mark, size: 7), alignment: pw.Alignment.center),
      ];

  static List<pw.Widget> _checklistCells(
    Object row,
    Map<int, FoodItemAnswer> answers,
  ) {
    if (row is! FoodItemModel) {
      // Sub-section title on grey, without lines between the columns.
      pw.Widget grey([pw.Widget? child]) => pw.Container(
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.all(4),
            decoration: const pw.BoxDecoration(
              color: _grey,
              border: pw.Border(top: _line, bottom: _line),
            ),
            child: child ?? pw.SizedBox(),
          );
      return [
        grey(),
        grey(_text('$row', bold: true)),
        for (final _ in _marks) grey(),
      ];
    }

    final answer = answers[row.id] ?? const FoodItemAnswer();
    return [
      _textCell('${row.id}'),
      _textCell(row.name),
      for (final mark in _marks)
        _cell(
          answer.isOn(mark) ? _tick() : pw.SizedBox(),
          alignment: pw.Alignment.center,
        ),
    ];
  }

  static pw.Widget _tick() => pw.CustomPaint(
        size: const PdfPoint(9, 8),
        painter: (canvas, size) {
          canvas
            ..setStrokeColor(PdfColors.black)
            ..setLineWidth(1.6)
            ..moveTo(1, size.y * 0.45)
            ..lineTo(size.x * 0.35, 1)
            ..lineTo(size.x - 0.5, size.y - 0.5)
            ..strokePath();
        },
      );

  // ---------------- Signatures ----------------

  static pw.Widget _signatures(
    FoodInspectionModel i,
    pw.ImageProvider? pic,
    pw.ImageProvider? inspector,
  ) {
    pw.Widget sign(String title, pw.ImageProvider? image) => _cell(
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _text(title, bold: true),
              if (image != null)
                pw.Image(
                  image,
                  width: 120,
                  height: 32,
                  fit: pw.BoxFit.contain,
                  alignment: pw.Alignment.centerLeft,
                ),
            ],
          ),
          width: 141,
          height: 50,
          alignment: pw.Alignment.topLeft,
        );
    pw.Widget name(String value) => _cell(
          _text('Print: $value', bold: true),
          width: 141,
          height: 50,
        );

    return pw.Row(
      children: [
        sign('Received by:', pic),
        name(i.picName),
        sign('Inspected by:', inspector),
        name(i.inspectedBy),
      ],
    );
  }

  // ---------------- Food codes and temperatures ----------------

  static pw.Widget _list(
    List<String> titles,
    List<List<String>> rows,
    List<double> widths,
  ) {
    return pw.Table(
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      columnWidths: {
        for (final (index, width) in widths.indexed)
          index: pw.FixedColumnWidth(width),
      },
      children: [
        pw.TableRow(
          repeat: true,
          children: [for (final title in titles) _textCell(title, bold: true)],
        ),
        for (final row in rows)
          pw.TableRow(children: [for (final text in row) _textCell(text)]),
      ],
    );
  }

  static pw.Widget _observations(
    List<FoodSectionNode> sections,
    Map<int, FoodItemAnswer> answers,
  ) {
    return _list(
      const ['Item Number', 'Code', 'Observations'],
      [
        for (final item in sections.expand((section) => section.items))
          for (final entry
              in answers[item.id]?.codes ?? const <FoodCodeEntry>[])
            if (!entry.isEmpty) ['${item.id}', entry.code, entry.comment],
      ],
      const [56, 100, 408],
    );
  }

  static pw.Widget _temperatures(List<FoodTemperatureEntry> temperatures) {
    final filled = temperatures.where((row) => !row.isEmpty);
    return _list(
      const ['SL No.', 'Item/Location', 'Temp'],
      [
        for (final (index, row) in filled.indexed)
          ['${index + 1}', row.location, row.temperature],
      ],
      const [56, 254, 254],
    );
  }

  // ---------------- Photos ----------------

  static List<pw.Widget> _photos(
    Map<FoodItemModel, List<pw.ImageProvider>> photos,
  ) {
    pw.Widget block(MapEntry<FoodItemModel, List<pw.ImageProvider>> entry) =>
        pw.Container(
          width: 282,
          padding: const pw.EdgeInsets.only(bottom: 14, right: 8),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _text('${entry.key.id}. ${entry.key.name}', size: 9),
              pw.SizedBox(height: 6),
              pw.Row(
                children: [
                  for (final image in entry.value)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(right: 6),
                      child: pw.Image(
                        image,
                        width: 130,
                        height: 130,
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );

    final entries = photos.entries.toList();
    return [
      pw.SizedBox(height: 14),
      pw.Center(child: _text('Inspection Image', bold: true, size: 13)),
      pw.SizedBox(height: 10),
      // Two items in each row.
      for (var index = 0; index < entries.length; index += 2)
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            block(entries[index]),
            if (index + 1 < entries.length) block(entries[index + 1]),
          ],
        ),
    ];
  }
}