import 'package:flutter/widgets.dart';

/// Call before opening a sheet or a dialog: closing it would otherwise give
/// the focus back to the last text field and bring the keyboard back over
/// the page.
void dropFocus() => FocusManager.instance.primaryFocus?.unfocus();
