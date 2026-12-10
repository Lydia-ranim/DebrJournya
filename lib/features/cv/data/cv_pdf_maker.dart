import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../cv_pdf.dart';
import '../domain/cv.dart';

/// Makes the PDF of a CV (E4); tests swap in a quick one.
typedef CvPdfMaker = Future<CvPdf> Function(CvContent cv);

final cvPdfMakerProvider = Provider<CvPdfMaker>((ref) {
  CvFonts? fonts;
  return (cv) async {
    final f = fonts ??= await CvFonts.load();
    return buildCvPdf(cv, lookupAppLocalizations(Locale(cv.language)), f);
  };
});
