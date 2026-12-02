import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/brand_header.dart';

/// The logo row (still Jobby + wordmark, as on A2) above every tab of the
/// two shells, so the brand stays in sight once the account is set up.
/// The tab below no longer needs the status-bar inset: this row takes it.
class BrandFrame extends StatelessWidget {
  const BrandFrame({super.key, required this.child});

  final Widget child;

  static const _padding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    Space.sm,
    Space.page,
    0,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: const Padding(padding: _padding, child: BrandHeader()),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
