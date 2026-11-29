import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// « Étape 1 sur 3 · 33% » over a thin moss bar (B1–B3).
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total});

  final int step;
  final int total;

  static const _padding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    9,
    Space.page,
    0,
  );
  static const _gap = 7.0;
  static const _bar = 6.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final fraction = (step / total).clamp(0.0, 1.0);
    return Padding(
      padding: _padding,
      child: Semantics(
        label: l.commonStepOf(step, total),
        child: ExcludeSemantics(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.commonStepOf(step, total),
                      style: type.stepLabel,
                    ),
                  ),
                  Text('${(fraction * 100).floor()}%', style: type.stepLabel),
                ],
              ),
              const SizedBox(height: _gap),
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(_bar)),
                child: SizedBox(
                  width: double.infinity,
                  height: _bar,
                  child: Stack(
                    children: [
                      Positioned.fill(child: ColoredBox(color: c.line)),
                      FractionallySizedBox(
                        widthFactor: fraction,
                        heightFactor: 1,
                        alignment: AlignmentDirectional.centerStart,
                        child: ColoredBox(color: c.brandAccent),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
