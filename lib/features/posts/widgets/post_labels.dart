import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/labels.dart';
import '../domain/post.dart';

/// « 1 500 DA / service », or « Non rémunéré » for volunteering.
String payText(
  AppLocalizations l, {
  required bool paid,
  int? amount,
  PayUnit? unit,
}) {
  if (!paid || amount == null) return l.postUnpaid;
  final per = unit == null ? '' : ' ${Fmt.per(l, unit.name)}';
  return '${Fmt.pay(l, amount)}$per';
}

/// « Ouverte » (eucalyptus), « Pourvue » (mist) or « Fermée » (plaster).
class PostStatusPill extends StatelessWidget {
  const PostStatusPill(this.status, {super.key, this.height = 25.5});

  final PostStatus status;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pill(
      AppLocalizations.of(context).postStatus(status.name),
      height: height,
      textStyle: context.type.pill,
      background: switch (status) {
        PostStatus.open => c.greenTile,
        PostStatus.filled => c.blueTile,
        PostStatus.closed => c.line,
      },
    );
  }
}
