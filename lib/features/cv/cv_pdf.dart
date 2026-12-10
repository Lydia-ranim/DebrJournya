import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import 'domain/cv.dart';

/// The fonts of the PDF: IBM Plex Sans Arabic has Latin letters too, so one
/// family serves both languages (the app's Manrope is a variable font, which
/// the PDF library can't embed).
class CvFonts {
  const CvFonts(this.regular, this.bold);

  final ByteData regular;
  final ByteData bold;

  static Future<CvFonts> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    return CvFonts(
      await b.load('assets/fonts/IBMPlexSansArabic-Medium.ttf'),
      await b.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'),
    );
  }
}

PdfColor _pdf(Color c) => PdfColor.fromInt(c.toARGB32());

/// A made PDF: its bytes and number of pages (E4 « 1 page · 184 Ko »).
typedef CvPdf = ({Uint8List bytes, int pages});

/// E4: the CV as an A4 PDF, made on the phone (CLAUDE.md §3). [l] gives the
/// section titles in the CV's language.
Future<CvPdf> buildCvPdf(
  CvContent cv,
  AppLocalizations l,
  CvFonts fonts,
) async {
  final regular = pw.Font.ttf(fonts.regular);
  final bold = pw.Font.ttf(fonts.bold);
  final soot = _pdf(Palette.soot);
  final moss = _pdf(Palette.moss);
  final ink = _pdf(Palette.ink);
  final ink2 = _pdf(Palette.ink2);
  final line = _pdf(Palette.line);
  final mist = _pdf(Palette.mist);
  const margin = 40.0;

  pw.Widget section(String title, List<pw.Widget> body) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(
          cv.rtl ? title : title.toUpperCase(),
          style: pw.TextStyle(
            font: bold,
            fontSize: 10.5,
            color: moss,
            letterSpacing: cv.rtl ? 0 : 0.8,
          ),
        ),
        pw.Container(
          margin: const pw.EdgeInsets.only(top: 4, bottom: 8),
          height: 0.8,
          color: line,
        ),
        ...body,
      ],
    ),
  );

  pw.TextStyle style(double size, PdfColor? color, bool strong) => pw.TextStyle(
    font: strong ? bold : regular,
    fontSize: size,
    color: color ?? ink,
    lineSpacing: 2,
  );

  // In an Arabic CV the PDF library loses the space where Arabic meets
  // digits or Latin (« أكتوبر 2026 ») and may reorder numbers. Short lines
  // are laid out here instead: one piece per run of the same direction.
  pw.Widget text(
    String s, {
    double size = 11,
    PdfColor? color,
    bool strong = false,
    bool short = false,
  }) {
    if (!cv.rtl || !short) {
      return pw.Text(s, style: style(size, color, strong));
    }
    return pw.Wrap(
      spacing: size * 0.3,
      crossAxisAlignment: pw.WrapCrossAlignment.center,
      children: [
        for (final (run, rtl) in directionRuns(s))
          pw.Text(
            run,
            textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            style: style(size, color, strong),
          ),
      ],
    );
  }

  pw.Widget experience(CvExperience e) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Wrap(
          spacing: 6,
          crossAxisAlignment: pw.WrapCrossAlignment.center,
          children: [
            text(e.title, strong: true, short: true),
            if (e.viaApp)
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 1,
                ),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: moss, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: text(
                  l.cvViaApp,
                  size: 8,
                  color: soot,
                  strong: true,
                  short: true,
                ),
              ),
          ],
        ),
        if (e.place.isNotEmpty || e.period.isNotEmpty)
          text(
            [e.place, e.period].where((s) => s.isNotEmpty).join(' · '),
            size: 9.5,
            color: ink2,
            short: true,
          ),
      ],
    ),
  );

  final doc = pw.Document(
    title: cv.fileName,
    author: cv.name,
    creator: 'DebrJournya',
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.only(bottom: margin),
      textDirection: cv.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      build: (context) => [
        pw.Container(
          color: soot,
          padding: const pw.EdgeInsets.symmetric(
            horizontal: margin,
            vertical: 26,
          ),
          child: pw.Row(
            children: [
              pw.Container(
                width: 54,
                height: 54,
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  color: mist,
                  shape: pw.BoxShape.circle,
                ),
                child: text(cv.initials, size: 18, strong: true),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    text(
                      cv.name,
                      size: 22,
                      color: PdfColors.white,
                      strong: true,
                    ),
                    if (cv.contactParts.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      text(
                        cv.contact,
                        size: 10,
                        color: PdfColors.white,
                        short: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: margin),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              if (cv.summary.isNotEmpty)
                section(l.cvSectionProfile, [text(cv.summary)]),
              if (cv.educationTitle.isNotEmpty)
                section(l.cvSectionEducation, [
                  text(cv.educationTitle, strong: true, short: true),
                  if (cv.educationDetail.isNotEmpty)
                    text(
                      cv.educationDetail,
                      size: 9.5,
                      color: ink2,
                      short: true,
                    ),
                ]),
              if (cv.experiences.isNotEmpty)
                section(l.cvSectionExperience, [
                  for (final e in cv.experiences) experience(e),
                ]),
              if (cv.volunteering.isNotEmpty)
                section(l.cvSectionVolunteering, [
                  for (final e in cv.volunteering) experience(e),
                ]),
              if (cv.skills.isNotEmpty || cv.languages.isNotEmpty)
                section(l.cvSectionSkills, [
                  if (cv.skills.isNotEmpty) text(cv.skills),
                  if (cv.languages.isNotEmpty) text(cv.languages),
                ]),
              if (cv.interests.isNotEmpty)
                section(l.cvItemInterests, [text(cv.interests)]),
            ],
          ),
        ),
      ],
    ),
  );
  final bytes = await doc.save();
  return (bytes: bytes, pages: doc.document.pdfPageList.pages.length);
}

final _arabic = RegExp(
  r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFEFF]',
);
final _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Splits [s] at its spaces into runs of one direction (true: right to
/// left). Punctuation between two runs of the same direction joins them
/// (« 2024 – 2026 » stays one left-to-right run).
List<(String, bool)> directionRuns(String s) {
  final words = s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  bool? dir(String w) =>
      _arabic.hasMatch(w) ? true : (_letterOrDigit.hasMatch(w) ? false : null);
  final runs = <(List<String>, bool?)>[];
  for (var i = 0; i < words.length; i++) {
    var d = dir(words[i]);
    if (d == null) {
      final before = runs.isEmpty ? null : runs.last.$2;
      bool? after;
      for (var j = i + 1; j < words.length && after == null; j++) {
        after = dir(words[j]);
      }
      if (before != null && before == after) d = before;
    }
    if (runs.isNotEmpty && runs.last.$2 == d && d != null) {
      runs.last.$1.add(words[i]);
    } else {
      runs.add(([words[i]], d));
    }
  }
  return [for (final (w, d) in runs) (w.join(' '), d ?? true)];
}
