import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:tarataram/core/models.dart';

final _telugu = RegExp(r'[\u0c00-\u0c7f]');
const _ink = PdfColor.fromInt(0xff2a1914);
const _terracotta = PdfColor.fromInt(0xff9c402f);
const _columnWidth = 484.0;

Future<pw.Widget> _line(
  String value, {
  double size = 11,
  bool bold = false,
  bool accent = false,
}) async {
  final color = accent ? _terracotta : _ink;
  if (!_telugu.hasMatch(value)) {
    return pw.Text(
      value,
      style: pw.TextStyle(
        color: color,
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    );
  }

  // PDF text widgets do not shape Telugu conjuncts. Flutter's paragraph
  // engine shapes each line before it is embedded at 288 dpi.
  final painter = TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        color: Color.fromARGB(
          255,
          (color.red * 255).round(),
          (color.green * 255).round(),
          (color.blue * 255).round(),
        ),
        fontFamily: 'Noto Sans',
        fontFamilyFallback: const ['Noto Sans Telugu'],
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontSize: size,
        height: 1.5,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: _columnWidth);
  const scale = 4.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(scale);
  painter.paint(canvas, Offset.zero);
  final picture = recorder.endRecording();
  final width = painter.width.ceil().clamp(1, _columnWidth.toInt());
  final height = painter.height.ceil().clamp(1, 12000);
  painter.dispose();
  try {
    final image = await picture.toImage(
      width * scale.toInt(),
      height * scale.toInt(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Unable to render Telugu text.');
      return pw.Image(
        pw.MemoryImage(data.buffer.asUint8List()),
        width: width.toDouble(),
        height: height.toDouble(),
      );
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

Iterable<String> _paragraphs(String text) sync* {
  for (final line in text.split(RegExp(r'\r?\n'))) {
    final words = line.trim().split(RegExp(r'\s+'));
    final pieces = <String>[];
    var length = 0;
    for (final word in words.where((item) => item.isNotEmpty)) {
      if (length + word.length > 500 && pieces.isNotEmpty) {
        yield pieces.join(' ');
        pieces.clear();
        length = 0;
      }
      if (word.length > 500) {
        final chars = word.runes.toList();
        for (var start = 0; start < chars.length; start += 350) {
          yield String.fromCharCodes(chars.skip(start).take(350));
        }
      } else {
        pieces.add(word);
        length += word.length + 1;
      }
    }
    if (pieces.isNotEmpty) yield pieces.join(' ');
  }
}

Future<Uint8List> buildKeepsake(
  Iterable<Recipe> recipes, {
  bool includeNames = false,
  PdfPageFormat pageFormat = PdfPageFormat.a4,
}) async {
  final document = pw.Document(
    title: 'tarataram family cookbook',
    author: 'tarataram',
    theme: pw.ThemeData.withFont(
      base: pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
      ),
      bold: pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
      ),
    ),
  );
  final wordmark = await _line('తరతరం', size: 26, accent: true, bold: true);
  final ingredientHeader = await _line(
    'INGREDIENTS   •   కావలసినవి',
    accent: true,
    bold: true,
  );
  final stepHeader = await _line(
    'METHOD   •   తయారీ విధానం',
    accent: true,
    bold: true,
  );
  for (final recipe in recipes) {
    final blocks = <pw.Widget>[
      if (recipe.name.isNotEmpty)
        for (final paragraph in _paragraphs(recipe.name))
          await _line(paragraph, size: 24, bold: true),
      if (recipe.teluguName.isNotEmpty)
        for (final paragraph in _paragraphs(recipe.teluguName))
          await _line(paragraph, size: 18, accent: true, bold: true),
      pw.SizedBox(height: 8),
      await _line('Serves ${recipe.servings}   •   ${recipe.servings} మందికి'),
      pw.SizedBox(height: 12),
    ];
    for (final text in [recipe.story, recipe.notes]) {
      for (final paragraph in _paragraphs(text)) {
        blocks.add(await _line(paragraph));
        blocks.add(pw.SizedBox(height: 5));
      }
    }
    if (includeNames && recipe.lovedBy.isNotEmpty) {
      blocks.add(
        await _line(
          'Loved by   •   ఇష్టపడేవారు   ${recipe.lovedBy.join(", ")}',
        ),
      );
    }
    blocks.addAll([
      pw.SizedBox(height: 12),
      ingredientHeader,
      pw.SizedBox(height: 5),
    ]);
    for (final role in IngredientRole.values) {
      for (final item in recipe.ingredients.where(
        (item) => item.role == role,
      )) {
        final quantity = [
          if (item.amount case final amount?)
            amount == amount.roundToDouble() ? amount.toInt() : amount,
          item.unit,
        ].where((part) => part.toString().isNotEmpty).join(' ');
        final names = [
          item.name,
          item.teluguName,
        ].where((part) => part.isNotEmpty).join('   •   ');
        for (final paragraph in _paragraphs(
          [quantity, names].where((x) => x.isNotEmpty).join('   '),
        )) {
          blocks.add(await _line(paragraph));
        }
      }
    }
    blocks.addAll([
      pw.SizedBox(height: 16),
      stepHeader,
      pw.SizedBox(height: 5),
    ]);
    for (final (index, step) in recipe.steps.indexed) {
      final details = [
        if (step.vessel.isNotEmpty) step.vessel,
        if (step.whistles != null) '${step.whistles} whistles',
        if (step.seconds != null) '${step.seconds} sec',
      ].join('   •   ');
      blocks.add(
        await _line(
          details.isEmpty ? '${index + 1}.' : '${index + 1}.   $details',
          bold: true,
        ),
      );
      for (final text in [step.text, step.teluguText]) {
        for (final paragraph in _paragraphs(text)) {
          blocks.add(await _line(paragraph));
        }
      }
      blocks.add(pw.SizedBox(height: 8));
    }
    document.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(42),
        maxPages: 200,
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 16),
          child: pw.Row(
            children: [
              wordmark,
              pw.SizedBox(width: 10),
              pw.Text(
                'tarataram',
                style: const pw.TextStyle(fontSize: 13, color: _terracotta),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${context.pageNumber}',
            style: const pw.TextStyle(fontSize: 10, color: _terracotta),
          ),
        ),
        build: (_) => blocks,
      ),
    );
  }
  return document.save();
}
