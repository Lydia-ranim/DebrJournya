/// Spots contact details (phone numbers, e-mails, links, @handles) in free
/// text. They may only be exchanged after an application is accepted (spec
/// F7), so bios, descriptions and messages refuse them. The database checks
/// the same patterns (`public.has_contact_info`); keep both in sync.
abstract final class ContactGuard {
  /// What may stand between two digits of a number: spaces, punctuation
  /// people use to disguise one, a comma not followed by a space (a list).
  static const _sep = r'(?:[\s ._/()|*•·–—-]|,(?!\s))';

  /// Dates and times, blanked first: « 05/12/2026 08:00 » is no number.
  static final _dateOrTime = RegExp(
    r'(?<!\d)[0-3]?\d([/.-])[01]?\d\1(?:20)\d\d(?!\d|[/.-]\d)'
    r'|(?<!\d)[0-2]?\d\s?[:hH]\s?[0-5]\d(?!\d)',
  );

  static final _patterns = [
    RegExp('(\\+|00)$_sep*213($_sep*\\d){8,9}'), // +213 …
    RegExp('(?<!\\d)0$_sep{0,3}[5-7]($_sep{0,3}\\d){8}(?!\\d)'), // mobile
    RegExp('(?<!\\d)0$_sep{0,3}[2-49]($_sep{0,3}\\d){7}(?!\\d)'), // landline
    // Mobile without its 0: 661 23 45 67, or digit by digit.
    RegExp('(?<!\\d)[5-7]\\d\\d($_sep{1,3}\\d\\d){3}(?!\\d)'),
    RegExp('(?<!\\d)[5-7]($_sep{1,3}\\d){8}(?!\\d)'),
    RegExp(r'\d{9,}'), // long digit runs
    RegExp(r'[\w.+\-]+@[\w\-]+\.[a-z]{2,}', caseSensitive: false), // e-mail
    RegExp(r'https?://|www\.', caseSensitive: false), // links
    RegExp(
      r'\b[\w\-]+\.(com|dz|net|org|fr|io|me|info|biz|co|app|link|ly)\b',
      caseSensitive: false,
    ), // bare domains
    RegExp(r'@[\w.]{2,}'), // @handles
  ];

  static bool hasContact(String text) {
    final t = _normal(text).replaceAll(_dateOrTime, ' x ');
    return _patterns.any((p) => p.hasMatch(t));
  }

  /// Western digits, invisible characters dropped.
  static String _normal(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r >= 0x0660 && r <= 0x0669) {
        b.writeCharCode(0x30 + r - 0x0660); // Arabic-Indic
      } else if (r >= 0x06F0 && r <= 0x06F9) {
        b.writeCharCode(0x30 + r - 0x06F0); // Eastern Arabic-Indic
      } else if (r >= 0xFF10 && r <= 0xFF19) {
        b.writeCharCode(0x30 + r - 0xFF10); // full-width
      } else if (!(r >= 0x200B && r <= 0x200F) &&
          !(r >= 0x202A && r <= 0x202E) &&
          !(r >= 0x2060 && r <= 0x2069) &&
          r != 0xFEFF) {
        b.writeCharCode(r);
      }
    }
    return b.toString();
  }
}
