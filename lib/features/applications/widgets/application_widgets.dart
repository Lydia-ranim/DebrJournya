import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/catalog/catalog.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/labels.dart';
import '../domain/application.dart';

/// « Yasmine B. » for « Yasmine Belkacem » (lists show the first name and
/// the initial of the last one).
String shortName(String fullName) {
  final words = fullName.trim().split(RegExp(r'\s+'));
  if (words.length < 2 || words.last.isEmpty) return fullName.trim();
  return '${words.first} ${words.last.characters.first.toUpperCase()}.';
}

/// « M1 Informatique » from catalogue keys (or typed text).
String studiesOf(AppLocalizations l, String field, String year, String lang) {
  final f = field.isEmpty ? '' : Catalog.labelOf(Catalog.fields, field, lang);
  final y = year.isEmpty ? '' : l.appYearShort(year);
  if (f.isEmpty || y.isEmpty) return f.isEmpty ? y : f;
  return l.appStudies(y, f);
}

/// « Batna 2 » for « Université Batna 2 »: list cards are narrow. Names
/// typed by the student are kept as written.
String universityShort(String value, String lang) {
  if (value.isEmpty) return '';
  final label = Catalog.labelOf(Catalog.universities, value, lang);
  if (Catalog.isCustom(value)) return label;
  const prefixes = [
    'Université d’',
    'Université de ',
    'Université ',
    'Centre universitaire de ',
    'جامعة ',
    'المركز الجامعي ',
  ];
  for (final prefix in prefixes) {
    if (label.startsWith(prefix) && label.length > prefix.length) {
      return label.substring(prefix.length);
    }
  }
  return label;
}

/// A person's avatar colour (green, blue or sand), the same on every
/// screen: picked from their id.
Color avatarColor(AppColors c, String id) {
  final palette = [c.greenSoft, c.blueTile, c.sandTile];
  var hash = 0;
  for (final unit in id.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return palette[hash % palette.length];
}

/// Envoyée · Vue · Acceptée · Refusée, with their icon and colour.
class ApplicationStatusPill extends StatelessWidget {
  const ApplicationStatusPill(this.status, {super.key, this.height = 28});

  final ApplicationStatus status;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (icon, background, border) = switch (status) {
      ApplicationStatus.sent => (LucideIcons.send, c.infoSoft, null),
      ApplicationStatus.viewed => (LucideIcons.eye, c.surface, c.line),
      ApplicationStatus.accepted => (LucideIcons.check, c.greenTile, null),
      ApplicationStatus.declined => (LucideIcons.x, c.dangerSoft, null),
    };
    return Pill(
      AppLocalizations.of(context).appStatus(status.name),
      height: height,
      icon: icon,
      textStyle: context.type.postTag,
      background: background,
      border: border,
    );
  }
}
