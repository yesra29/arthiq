/// Geometry-aware text for statement parsing. Pure Dart: the PDF library only
/// supplies glyph boxes (see `pdf_reader.dart`), so everything here is
/// testable without a PDF engine.
library;

import 'dart:math' as math;

/// One character with its box on the page (y grows upward, as in PDF).
class Glyph {
  const Glyph(this.char, this.left, this.right, this.top, this.bottom);
  final String char;
  final double left, right, top, bottom;
}

/// A run of text without wide gaps.
class Cell {
  const Cell(this.text, this.x0, this.x1);
  final String text;
  final double x0, x1;
  double get center => (x0 + x1) / 2;

  @override
  String toString() => 'Cell($text)';
}

/// A visual line made of cells, left to right.
class TextLine {
  TextLine(this.cells);
  final List<Cell> cells;

  String get text => cells.map((c) => c.text).join(' ');
  bool get isEmpty => cells.isEmpty;
}

/// A page of lines, top to bottom.
class PageText {
  const PageText(this.lines);
  final List<TextLine> lines;
}

/// Builds lines from glyph boxes: rows by vertical position, words by gaps,
/// cells by wider gaps.
List<TextLine> linesFromGlyphs(List<Glyph> glyphs) {
  final visible = glyphs
      .where((g) => g.char != '\n' && g.char != '\r' && g.right >= g.left)
      .toList();
  if (visible.isEmpty) return const [];
  visible.sort(
    (a, b) => ((b.top + b.bottom) / 2).compareTo((a.top + a.bottom) / 2),
  );
  // Glyph boxes are tight around the ink, so punctuation sits lower and is
  // shorter than digits. Row membership is judged against the page's typical
  // glyph height instead of the glyph's own.
  final heights =
      visible.map((g) => g.top - g.bottom).where((h) => h > 0).toList()..sort();
  final typical = heights.isEmpty ? 1.0 : heights[heights.length ~/ 2];
  final rows = <List<Glyph>>[];
  for (final g in visible) {
    final cy = (g.top + g.bottom) / 2;
    final h = math.max(g.top - g.bottom, typical);
    if (rows.isNotEmpty) {
      final r = rows.last;
      final ry =
          r.map((e) => (e.top + e.bottom) / 2).reduce((a, b) => a + b) /
          r.length;
      if ((ry - cy).abs() <= h * 0.75) {
        r.add(g);
        continue;
      }
    }
    rows.add([g]);
  }
  final out = <TextLine>[];
  for (final r in rows) {
    r.sort((a, b) => a.left.compareTo(b.left));
    final h = r.map((g) => g.top - g.bottom).reduce(math.max);
    final words = <Cell>[];
    final buf = StringBuffer();
    double x0 = 0, x1 = 0;
    void flush() {
      if (buf.isNotEmpty) words.add(Cell(buf.toString(), x0, x1));
      buf.clear();
    }

    for (final g in r) {
      if (g.char.trim().isEmpty) {
        flush();
        continue;
      }
      if (buf.isNotEmpty && g.left - x1 > h * 0.8) flush();
      if (buf.isEmpty) x0 = g.left;
      buf.write(g.char);
      x1 = g.right;
    }
    flush();
    final line = _mergeWords(words);
    if (!line.isEmpty) out.add(line);
  }
  return out;
}

/// Words closer than 1.5 average character widths belong to one cell.
TextLine _mergeWords(List<Cell> words) {
  if (words.isEmpty) return TextLine(const []);
  var chars = 0;
  var width = 0.0;
  for (final w in words) {
    chars += w.text.length;
    width += w.x1 - w.x0;
  }
  final avg = chars == 0 ? 1.0 : width / chars;
  final cells = <Cell>[];
  var cur = words.first;
  for (final w in words.skip(1)) {
    if (w.x0 - cur.x1 <= avg * 1.5) {
      cur = Cell('${cur.text} ${w.text}', cur.x0, w.x1);
    } else {
      cells.add(cur);
      cur = w;
    }
  }
  cells.add(cur);
  return TextLine(cells);
}

/// Fixture helper: a monospace block where every character is one unit wide,
/// so a character's index is its x position. Pages are separated by a line
/// containing only `\f`.
List<PageText> pagesFromMonospace(String block) {
  final pages = <PageText>[];
  for (final page in block.split('\f')) {
    final lines = <TextLine>[];
    for (final raw in page.split('\n')) {
      if (raw.trim().isEmpty) continue;
      final glyphs = <Glyph>[
        for (var i = 0; i < raw.length; i++)
          Glyph(raw[i], i.toDouble(), i + 1.0, 1.0, 0.0),
      ];
      // Vertical position is irrelevant here: one call per line.
      final l = linesFromGlyphs(glyphs);
      lines.addAll(l);
    }
    pages.add(PageText(lines));
  }
  return pages;
}
