import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'layout.dart';
import 'models.dart';

/// Largest PDF accepted. The file is held in memory only.
const int kMaxStatementBytes = 25 * 1024 * 1024;

/// Reads the text layer of a PDF into positioned lines.
///
/// The bytes stay in memory: no temporary file is written, and nothing is
/// logged. There is no OCR: an image-only PDF yields no text and the parser
/// reports it as scanned.
abstract class StatementTextReader {
  Future<List<PageText>> read(Uint8List bytes, {String? password});
}

class PdfrxStatementReader implements StatementTextReader {
  const PdfrxStatementReader();

  @override
  Future<List<PageText>> read(Uint8List bytes, {String? password}) async {
    if (bytes.length > kMaxStatementBytes) {
      throw const StatementException(StatementProblem.tooLarge);
    }
    await pdfrxFlutterInitialize();
    PdfDocument doc;
    try {
      doc = await PdfDocument.openData(
        bytes,
        passwordProvider: password == null ? null : () => password,
        firstAttemptByEmptyPassword: true,
      );
    } on PdfPasswordException {
      throw StatementException(
        password == null
            ? StatementProblem.passwordRequired
            : StatementProblem.wrongPassword,
      );
    } catch (_) {
      throw const StatementException(StatementProblem.unreadable);
    }
    try {
      final pages = <PageText>[];
      for (final page in doc.pages) {
        final raw = await page.loadText();
        if (raw == null) {
          pages.add(const PageText([]));
          continue;
        }
        final glyphs = <Glyph>[];
        final n = raw.fullText.length < raw.charRects.length
            ? raw.fullText.length
            : raw.charRects.length;
        for (var i = 0; i < n; i++) {
          final r = raw.charRects[i];
          glyphs.add(Glyph(raw.fullText[i], r.left, r.right, r.top, r.bottom));
        }
        pages.add(PageText(linesFromGlyphs(glyphs)));
      }
      return pages;
    } finally {
      await doc.dispose();
    }
  }
}
