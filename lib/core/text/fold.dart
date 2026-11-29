/// Lower-cases [s] and drops what doesn't matter when searching names typed
/// on a phone: French accents, Arabic hamza / tā' marbūṭa / alif maqṣūra
/// variants, hyphens and apostrophes, repeated spaces.
String foldText(String s) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().runes) {
    var c = String.fromCharCode(ch);
    final i = from.indexOf(c);
    if (i >= 0) c = to[i];
    c = switch (c) {
      'أ' || 'إ' || 'آ' => 'ا',
      'ة' => 'ه',
      'ى' => 'ي',
      '-' || "'" || '’' || '·' => ' ',
      _ => c,
    };
    b.write(c);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
