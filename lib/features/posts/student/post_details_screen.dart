import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/catalog/catalog.dart';
import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/matching/schedule.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/icon_tile.dart';
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/labels.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/top_bar.dart';
import '../../student/domain/student_profile.dart';
import '../../student/student_draft.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import 'post_card.dart';

/// B7 « Détail d’une offre » and, for events, B8 « Détail événement »:
/// everything about one post, and « Postuler » / « Participer ».
///
/// [initial] is the copy the feed card already had: shown while the post
/// loads, and when the phone is offline.
class PostDetailsScreen extends ConsumerStatefulWidget {
  const PostDetailsScreen({
    super.key,
    required this.postId,
    this.initial,
    required this.onBack,
    required this.onApply,
    required this.onSetupNeeded,
  });

  final String postId;
  final Post? initial;
  final VoidCallback onBack;

  /// The student has a profile: go on to B9 « Confirmer ».
  final ValueChanged<Post> onApply;

  /// Setup was skipped: the profile must be filled in first.
  final VoidCallback onSetupNeeded;

  @override
  ConsumerState<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends ConsumerState<PostDetailsScreen> {
  var _checking = false;

  static const _topGap = 12.0;
  static const _pillHeight = 28.0;
  static const _pillGap = 6.5;
  static const _pillsToTitle = 9.5;
  static const _titleToPay = 9.0;
  static const _payToCard = 18.0;
  static const _titleToUnpaid = 11.0;
  static const _unpaidToCard = 20.5;
  static const _blockGap = 20.5;
  static const _tileGap = 10.5;
  static const _labelGap = 8.5;
  static const _labelToText = 7.5;
  static const _labelToChips = 10.5;
  static const _sectionGap = 20.5;
  static const _chipGap = 8.0;

  Future<void> _apply(Post post) async {
    setState(() => _checking = true);
    StudentProfile? profile;
    var known = true;
    try {
      profile = await ref.read(myStudentProfileProvider.future);
    } on Object {
      // Offline: B9 checks again before sending.
      known = false;
    }
    if (!mounted) return;
    setState(() => _checking = false);
    if (known && (profile == null || !profile.onboarded)) {
      widget.onSetupNeeded();
    } else {
      widget.onApply(post);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final details = ref.watch(postDetailsProvider(widget.postId));
    final header = TopBar(onBack: widget.onBack);
    final post = details.hasValue ? details.value : widget.initial;

    if (post == null) {
      final Widget body;
      if (details.hasValue) {
        body = Text(
          l.b7NotFound,
          style: context.type.stateText,
          textAlign: TextAlign.center,
        );
      } else if (details.hasError) {
        body = LoadFailure(
          error: details.error!,
          onRetry: () => ref.invalidate(postDetailsProvider(widget.postId)),
        );
      } else {
        body = const LoadingDots();
      }
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              header,
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Space.page),
                    child: body,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final geo = ref.watch(geoProvider);
    final owned = {...?ref.watch(myStudentProfileProvider).value?.skills};
    final event = post.kind == PostKind.event;
    final match = post.match;
    final place = geo.place(post.communeId, lang);
    final s = post.schedule;
    final severalDays =
        s.kind == ScheduleKind.recurring ||
        (s.dateEnd != null && !DateUtils.isSameDay(s.dateStart, s.dateEnd));
    final km = post.distanceKm;
    final where = post.address.trim().isEmpty ? place : post.address;

    return FormPage(
      topGap: _topGap,
      header: header,
      bottom: BottomActionBar(child: _action(l, post)),
      children: [
        Wrap(
          spacing: _pillGap,
          runSpacing: _pillGap,
          children: [
            Pill(
              l.postKind(post.kind.name),
              height: _pillHeight,
              textStyle: type.postTag,
              background: c.background,
              border: c.line,
            ),
            if (match != null) MatchPill(match, height: _pillHeight),
          ],
        ),
        const SizedBox(height: _pillsToTitle),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            post.title,
            style: type.detailTitle,
            textDirection: textDirectionOf(post.title),
            textAlign: startAlign(context),
          ),
        ),
        if (post.paid) ...[
          const SizedBox(height: _titleToPay),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PayText(post: post, large: true),
          ),
          const SizedBox(height: _payToCard),
        ] else ...[
          const SizedBox(height: _titleToUnpaid),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Pill(
              l.postUnpaidTag,
              height: 34,
              icon: LucideIcons.heart,
              textStyle: type.unpaidTag,
              background: c.blueTile,
            ),
          ),
          const SizedBox(height: _unpaidToCard),
          if (event) ...[const _Gains(), const SizedBox(height: _blockGap)],
        ],
        _EmployerCard(post: post),
        const SizedBox(height: _blockGap),
        _FactGrid(
          gap: _tileGap,
          facts: [
            (
              LucideIcons.calendar,
              l.b7Dates(severalDays ? 'true' : 'false'),
              Fmt.when(l, s),
            ),
            (LucideIcons.clock, l.b7Hours, Fmt.hours(l, s.start, s.end)),
            (
              LucideIcons.users,
              l.b7Places,
              l.b7PlacesValue(
                (post.places - post.acceptedCount).clamp(0, post.places),
                post.places,
              ),
            ),
            if (event || km == null)
              (LucideIcons.mapPin, l.b8Place, event ? where : place)
            else
              (LucideIcons.mapPin, l.b7Distance, Fmt.km(l, km)),
          ],
        ),
        if (!event) ...[
          const SizedBox(height: _blockGap),
          _FitBox(cells: post.matchingCells),
          const SizedBox(height: _sectionGap),
          SectionLabel(l.b7Address),
          const SizedBox(height: _labelGap),
          _AddressRow(address: where, place: place),
        ],
        if (post.description.isNotEmpty) ...[
          const SizedBox(height: _sectionGap),
          SectionLabel(l.b7Description),
          const SizedBox(height: _labelToText),
          Text(
            post.description,
            style: type.detailText,
            textDirection: textDirectionOf(post.description),
            textAlign: startAlign(context),
          ),
        ],
        if (post.skills.isNotEmpty || post.languages.isNotEmpty) ...[
          const SizedBox(height: _sectionGap),
          SectionLabel(l.b7Requirements),
          const SizedBox(height: _labelToChips),
          Wrap(
            spacing: _chipGap,
            runSpacing: _chipGap,
            children: [
              for (final skill in post.skills)
                _SkillChip(
                  label: Catalog.skill(skill, lang),
                  owned: owned.contains(skill),
                ),
              for (final code in post.languages)
                Pill(
                  Catalog.labelOf(Catalog.languages, code, lang),
                  height: _pillHeight,
                  textStyle: type.postTag,
                  background: c.blueTile,
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// « Postuler » / « Participer », or why the student can't.
  Widget _action(AppLocalizations l, Post post) {
    final String? blocked;
    if (post.applied) {
      blocked = l.postApplied;
    } else if (post.status == PostStatus.closed || post.isPast) {
      blocked = l.b7Closed;
    } else if (!post.acceptsApplications) {
      blocked = l.b7Full;
    } else {
      blocked = null;
    }
    return AppButton(
      label: blocked ?? (post.kind == PostKind.event ? l.b8Join : l.b7Apply),
      icon: post.applied ? LucideIcons.check : null,
      loading: _checking,
      onPressed: blocked != null || _checking ? null : () => _apply(post),
    );
  }
}

/// The business behind the post: initials, name, verified or not.
class _EmployerCard extends StatelessWidget {
  const _EmployerCard({required this.post});

  final Post post;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 15, 15);
  static const _tile = 48.0;
  static const _gap = 13.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    return AppCard(
      padding: _padding,
      child: Row(
        children: [
          InitialsTile(
            name: post.employerName,
            color: c.greenSoft,
            size: _tile,
            style: type.optionTitle,
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        post.employerName,
                        style: type.optionTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: textDirectionOf(post.employerName),
                        textAlign: startAlign(context),
                      ),
                    ),
                    if (post.employerVerified) ...[
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.shieldCheck,
                        size: 16,
                        color: c.textSecondary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  post.employerVerified ? l.postVerified : l.b7Unverified,
                  style: type.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The 2 × 2 tiles: dates, hours, places left, distance or place.
class _FactGrid extends StatelessWidget {
  const _FactGrid({required this.facts, required this.gap});

  final List<(IconData, String, String)> facts;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < facts.length; i += 2) ...[
          if (i > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _Fact(facts[i])),
                SizedBox(width: gap),
                Expanded(
                  child: i + 1 < facts.length
                      ? _Fact(facts[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.fact);

  final (IconData, String, String) fact;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 12, 16);
  static const _icon = 34.0;
  static const _iconToLabel = 8.5;
  static const _labelToValue = 2.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final (icon, label, value) = fact;
    return AppCard(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(
            color: c.greenSoft,
            size: _icon,
            child: Icon(icon, size: 17, color: c.textPrimary),
          ),
          const SizedBox(height: _iconToLabel),
          Text(label, style: type.caption),
          const SizedBox(height: _labelToValue),
          Text(
            value,
            style: type.optionTitle,
            textDirection: textDirectionOf(value),
            textAlign: startAlign(context),
          ),
        ],
      ),
    );
  }
}

/// « Ça colle à tes dispos » and the free slots the post falls in — or a
/// note that it's outside them.
class _FitBox extends StatelessWidget {
  const _FitBox({required this.cells});

  /// Grid cells (`day * 4 + slot`) both the post and the student have.
  final int cells;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 14, 17, 14);
  static const _radius = 18.0;
  static const _icon = 19.0;
  static const _gap = 11.5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final fits = cells != 0;
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: fits ? c.greenSoft : c.infoSoft,
        borderRadius: const BorderRadius.all(Radius.circular(_radius)),
        border: Border.all(color: fits ? c.greenLine : c.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 2),
            child: Icon(
              fits ? LucideIcons.check : LucideIcons.calendarX,
              size: _icon,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fits ? l.b7FitTitle : l.b7NoFitTitle,
                  style: type.gainTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  fits ? Fmt.freeSlots(l, cells) : l.b7NoFitText,
                  style: type.postText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small drawn map, the exact address and its commune.
class _AddressRow extends StatelessWidget {
  const _AddressRow({required this.address, required this.place});

  final String address;
  final String place;

  static const _map = 72.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Row(
      children: [
        const _MiniMap(size: _map),
        const SizedBox(width: _gap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                address,
                style: type.optionTitle,
                textDirection: textDirectionOf(address),
                textAlign: startAlign(context),
              ),
              Text(place, style: type.postText),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.size});

  final double size;

  static const _radius = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(_radius)),
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RoadPainter(land: c.mapLand, road: c.surface),
            child: Center(
              child: Icon(LucideIcons.mapPin, size: 22, color: c.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beige ground crossed by one white road, as in the mockup.
class _RoadPainter extends CustomPainter {
  const _RoadPainter({required this.land, required this.road});

  final Color land;
  final Color road;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = land);
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h * 0.58)
      ..lineTo(w, h * 0.30)
      ..lineTo(w, h * 0.44)
      ..lineTo(0, h * 0.72)
      ..close();
    canvas.drawPath(path, Paint()..color = road);
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.land != land || old.road != road;
}

/// A required skill; a check mark when the student has it.
class _SkillChip extends StatelessWidget {
  const _SkillChip({required this.label, required this.owned});

  final String label;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final chip = Pill(
      label,
      height: 28,
      icon: owned ? LucideIcons.check : null,
      textStyle: context.type.postTag,
      background: owned ? c.greenSoft : c.background,
      border: owned ? null : c.line,
    );
    return owned
        ? Semantics(
            label: l.b7OwnedSkill(label),
            excludeSemantics: true,
            child: chip,
          )
        : chip;
  }
}

/// B8 « Ce que tu y gagnes » — what volunteering brings.
class _Gains extends StatelessWidget {
  const _Gains();

  static const _padding = EdgeInsetsDirectional.fromSTEB(17, 16.5, 17, 17.5);
  static const _titleGap = 15.5;
  static const _itemGap = 14.5;
  static const _icon = 40.0;
  static const _iconGap = 13.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final items = [
      (LucideIcons.award, l.b8Gain1Title, l.b8Gain1Text),
      (LucideIcons.briefcase, l.b8Gain2Title, l.b8Gain2Text),
      (LucideIcons.network, l.b8Gain3Title, l.b8Gain3Text),
    ];
    return AppCard(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.b8GainsTitle, style: type.optionTitle),
          const SizedBox(height: _titleGap),
          for (final (i, (icon, title, text)) in items.indexed) ...[
            if (i > 0) const SizedBox(height: _itemGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(
                  color: c.blueTile,
                  size: _icon,
                  child: Icon(icon, size: 20, color: c.textPrimary),
                ),
                const SizedBox(width: _iconGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: type.gainTitle),
                      Text(text, style: type.postText),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
