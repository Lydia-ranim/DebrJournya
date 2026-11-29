import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/tokens.dart';

/// A grey placeholder block (F « Chargement »).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = 8,
  });

  /// Null = as wide as allowed.
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.colors.skeleton,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
      ),
    );
  }
}

/// Placeholder cards while a list loads (F « Chargement (squelette) »).
/// Still, announced once to screen readers.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, required this.label, this.count = 3});

  /// What is loading, for screen readers.
  final String label;
  final int count;

  static const _cardGap = 12.5;
  static const _pill = SkeletonBox(width: 58, height: 22, radius: 11);
  static const _pillShort = SkeletonBox(width: 40, height: 22, radius: 11);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(Space.page),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(height: _cardGap),
          itemBuilder: (context, _) => Container(
            padding: const EdgeInsets.all(Space.lg),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: const BorderRadius.all(Radius.circular(Radii.tile)),
              border: Border.all(color: c.line),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _pill,
                    SizedBox(width: Space.sm),
                    _pillShort,
                  ],
                ),
                SizedBox(height: Space.md),
                SkeletonBox(width: 190, height: 16),
                SizedBox(height: Space.sm),
                SkeletonBox(width: 120, height: 11),
                SizedBox(height: Space.sm),
                SkeletonBox(width: null, height: 11),
                SizedBox(height: Space.md),
                SkeletonBox(width: 110, height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
