import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

/// Direction of text a person wrote (bio, message): the direction of its
/// first strong character, as Android does, so a French bio stays LTR in
/// the Arabic app and the other way round. Null when it has no letters:
/// the screen's direction applies.
TextDirection? textDirectionOf(String text) {
  if (Bidi.startsWithRtl(text)) return TextDirection.rtl;
  if (Bidi.startsWithLtr(text)) return TextDirection.ltr;
  return null;
}

/// Wraps text a person wrote (a name) in a bidi isolate (FSI … PDI) before
/// it is joined with words in the app's language, so « Yasmine B. » keeps
/// its dot on the right side inside an Arabic line.
String isolate(String text) => text.isEmpty ? '' : '\u2068$text\u2069';

/// Aligns text a person wrote with the screen's start side whatever its own
/// direction, so a French address in the Arabic app still hugs its icon and
/// a wrapped French title lines up on the right like the rest of the page.
TextAlign startAlign(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? TextAlign.right
    : TextAlign.left;
