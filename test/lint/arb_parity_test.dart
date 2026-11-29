// French is the template; every string must exist in Arabic with the same
// placeholders, and no translation may be left empty.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _read(String lang) =>
    jsonDecode(File('lib/core/l10n/app_$lang.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

/// Argument names of an ICU message: `{name}` and the variable of
/// `{name, plural, …}`, also inside sub-messages — not the sub-message
/// bodies themselves (`=1{Code incorrect…}`, `m5{mai}`).
Set<String> _placeholders(String text) {
  final names = <String>{};
  final argument = RegExp(r'\{\s*(\w+)\s*([},])');
  // true = inside an argument's options, false = inside a sub-message body.
  final stack = <bool>[];
  var i = 0;
  while (i < text.length) {
    final c = text[i];
    final inOptions = stack.isNotEmpty && stack.last;
    if (c == '{' && !inOptions) {
      final m = argument.matchAsPrefix(text, i);
      if (m != null) {
        names.add(m.group(1)!);
        if (m.group(2) == ',') stack.add(true);
        i = m.end;
        continue;
      }
    } else if (c == '{') {
      stack.add(false);
    } else if (c == '}' && stack.isNotEmpty) {
      stack.removeLast();
    }
    i++;
  }
  return names;
}

void main() {
  final fr = _read('fr');
  final ar = _read('ar');

  test('Arabic has exactly the French keys', () {
    expect(_keys(ar).difference(_keys(fr)), isEmpty, reason: 'only in AR');
    expect(_keys(fr).difference(_keys(ar)), isEmpty, reason: 'missing in AR');
  });

  test('every French string documents where it is used', () {
    final undocumented = _keys(fr)
        .where((k) => (fr['@$k'] as Map?)?['description'] == null);
    expect(undocumented, isEmpty);
  });

  test('placeholders match and nothing is empty', () {
    for (final key in _keys(fr)) {
      final f = fr[key] as String;
      final a = ar[key] as String?;
      expect(a, isNotNull, reason: key);
      expect(a!.trim(), isNotEmpty, reason: key);
      expect(_placeholders(a), _placeholders(f), reason: key);
    }
  });
}
