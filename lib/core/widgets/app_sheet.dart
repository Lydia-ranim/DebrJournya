import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// Opens a bottom sheet in the app's style, its content kept above the
/// system navigation bar and the keyboard (`useSafeArea` only keeps a sheet
/// away from the top and the sides; on Android 15+ apps draw edge to edge,
/// so without this the last button sat under the navigation bar).
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: context.colors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (context) => _BottomInset(child: builder(context)),
  );
}

/// Room for the keyboard when it is open, else for the navigation bar
/// (the keyboard already covers the bar, so not both).
class _BottomInset extends StatelessWidget {
  const _BottomInset({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: child,
    );
  }
}
