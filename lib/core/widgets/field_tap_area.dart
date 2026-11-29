import 'package:flutter/material.dart';

/// Makes the whole of a text box open the keyboard: the text field inside is
/// only as tall as its line of text.
class FieldTapArea extends StatelessWidget {
  const FieldTapArea({super.key, required this.child});

  final Widget child;

  static EditableTextState? _editable(Element root) {
    EditableTextState? found;
    void visit(Element e) {
      if (found != null) return;
      if (e is StatefulElement && e.state is EditableTextState) {
        found = e.state as EditableTextState;
      } else {
        e.visitChildren(visit);
      }
    }

    visit(root);
    return found;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: () => _editable(context as Element)?.requestKeyboard(),
    child: child,
  );
}
