import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/labels.dart';
import '../domain/post.dart';

/// Colour of a business's initials tile, fixed per business.
Color employerTone(AppColors c, String employerId) {
  final tones = [c.greenTile, c.blueTile, c.segmentTrack];
  return tones[employerId.hashCode.abs() % tones.length];
}

/// Where a post is and how far: « Batna · 2 km ».
String postPlace(AppLocalizations l, Geo geo, Post post, String lang) {
  final place = geo.place(post.communeId, lang);
  final km = post.distanceKm;
  return km == null ? place : l.postPlaceKm(place, Fmt.km(l, km));
}

/// A post in the student feed (B4): who, what, match, when, where, pay.
class PostCard extends ConsumerWidget {
  const PostCard({super.key, required this.post, required this.onOpen});

  final Post post;
  final VoidCallback onOpen;

  static const _padding = EdgeInsetsDirectional.fromSTEB(17.5, 17, 17.5, 17);
  static const _tile = 52.0;
  static const _tileGap = 12.5;
  static const _titleToEmployer = 3.0;
  static const _headToText = 12.5;
  static const _textToTags = 13.0;
  static const _tagGap = 6.0;
  static const _tagHeight = 28.0;
  static const _tagsToRows = 12.0;
  static const _rowGap = 4.0;
  static const _rowsToDivider = 13.5;
  static const _dividerToFoot = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final p = post;
    final match = p.match;

    return AppCard(
      onTap: onOpen,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsTile(
                name: p.employerName,
                color: employerTone(c, p.employerId),
                size: _tile,
              ),
              const SizedBox(width: _tileGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      style: type.postTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDirectionOf(p.title),
                      textAlign: startAlign(context),
                    ),
                    const SizedBox(height: _titleToEmployer),
                    EmployerLine(
                      name: p.employerName,
                      verified: p.employerVerified,
                    ),
                  ],
                ),
              ),
              if (match != null) ...[
                const SizedBox(width: Space.sm),
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 2.5),
                  child: MatchPill(match),
                ),
              ],
            ],
          ),
          // The description is optional (C3).
          if (p.description.isNotEmpty) ...[
            const SizedBox(height: _headToText),
            Text(
              p.description,
              style: type.postText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: textDirectionOf(p.description),
              textAlign: startAlign(context),
            ),
          ],
          const SizedBox(height: _textToTags),
          Wrap(
            spacing: _tagGap,
            runSpacing: _tagGap,
            children: [
              Pill(
                l.postKind(p.kind.name),
                height: _tagHeight,
                textStyle: type.postTag,
                background: c.background,
                border: c.line,
              ),
              if (!p.paid)
                Pill(
                  l.postUnpaidTag,
                  height: _tagHeight,
                  textStyle: type.postTag,
                  background: c.blueTile,
                ),
              if (p.applied)
                Pill(
                  l.postApplied,
                  height: _tagHeight,
                  icon: LucideIcons.check,
                  textStyle: type.postTag,
                  background: c.infoSoft,
                ),
            ],
          ),
          const SizedBox(height: _tagsToRows),
          InfoLine(LucideIcons.calendar, Fmt.schedule(l, p.schedule)),
          const SizedBox(height: _rowGap),
          InfoLine(
            LucideIcons.mapPin,
            postPlace(l, ref.watch(geoProvider), p, lang),
          ),
          const SizedBox(height: _rowsToDivider),
          Divider(height: 1, thickness: 1, color: c.line),
          const SizedBox(height: _dividerToFoot),
          Row(
            children: [
              Expanded(child: PayText(post: p)),
              const SizedBox(width: Space.md),
              _SeeButton(label: l.b4See, onPressed: onOpen),
            ],
          ),
        ],
      ),
    );
  }
}

/// « Café Ezzahra ✓ » — the business name and its verified badge.
class EmployerLine extends StatelessWidget {
  const EmployerLine({super.key, required this.name, required this.verified});

  final String name;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Flexible(
          child: Text(
            name,
            style: context.type.postEmployer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: textDirectionOf(name),
            textAlign: startAlign(context),
          ),
        ),
        if (verified) ...[
          const SizedBox(width: 6),
          Icon(
            LucideIcons.shieldCheck,
            size: 16,
            color: c.textSecondary,
            semanticLabel: AppLocalizations.of(context).postVerified,
          ),
        ],
      ],
    );
  }
}

/// Green « 87% » pill.
class MatchPill extends StatelessWidget {
  const MatchPill(this.match, {super.key, this.height = 23.5, this.textStyle});

  final int match;
  final double height;

  /// Defaults to `context.type.match`.
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Pill(
      AppLocalizations.of(context).postMatch(match),
      height: height,
      textStyle: textStyle ?? context.type.match,
      background: context.colors.greenTile,
    );
  }
}

/// An icon and a grey line of text (when, where).
class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  static const _icon = 16.0;
  static const _gap = 5.5;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 2),
          child: Icon(icon, size: _icon, color: context.colors.textSecondary),
        ),
        const SizedBox(width: _gap),
        Expanded(
          child: Text(
            text,
            style: context.type.postText,
            textDirection: textDirectionOf(text),
            textAlign: startAlign(context),
          ),
        ),
      ],
    );
  }
}

/// « 1 500 DA / service », or « Non rémunéré ».
class PayText extends StatelessWidget {
  const PayText({super.key, required this.post, this.large = false});

  final Post post;

  /// B7's bigger version.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final amountStyle = large ? type.detailPay : type.postPay;
    final unitStyle = large ? type.detailPayUnit : type.postPayUnit;
    final amount = post.payAmount;
    final unit = post.payUnit;
    if (!post.paid || amount == null || unit == null) {
      return Text(l.postUnpaid, style: amountStyle.copyWith(fontSize: 19));
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: Fmt.pay(l, amount), style: amountStyle),
          WidgetSpan(child: SizedBox(width: large ? 5 : 3.5)),
          TextSpan(text: Fmt.per(l, unit.name), style: unitStyle),
        ],
      ),
    );
  }
}

/// Small dark « Voir › » button of a feed card.
class _SeeButton extends StatelessWidget {
  const _SeeButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  static const _height = 40.0;
  static const _radius = 14.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 0, 12, 0);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.primary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_radius)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          height: _height,
          padding: _padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: context.type.button.copyWith(color: c.onPrimary),
              ),
              const SizedBox(width: 6),
              Icon(LucideIcons.chevronRightDir, size: 18, color: c.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}
