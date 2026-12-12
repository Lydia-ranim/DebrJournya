import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/backend/clock.dart';
import '../../../core/catalog/catalog.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/labels.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/state_view.dart';
import '../../../core/widgets/top_bar.dart';
import '../../posts/data/post_repository.dart';
import '../../posts/student/post_card.dart';
import '../data/application_repository.dart';
import '../domain/application.dart';
import '../widgets/application_widgets.dart';

enum _Sort { match, recent }

/// C6 « Candidats »: the applications to one post ([postId], from C5), or
/// to all the employer's posts (the « Candidats » tab, no [onBack]). Best
/// match or most recent first; « Nouveau » marks the ones not opened yet.
class ApplicantsScreen extends ConsumerStatefulWidget {
  const ApplicantsScreen({
    super.key,
    this.postId,
    this.onBack,
    required this.onOpen,
  });

  final String? postId;
  final VoidCallback? onBack;

  /// A card or « Voir le profil complet »: C7.
  final ValueChanged<Applicant> onOpen;

  @override
  ConsumerState<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends ConsumerState<ApplicantsScreen> {
  var _sort = _Sort.match;

  /// Under the logo row (BrandFrame): 8 pt, as on C4.
  static const _tabHeaderPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    Space.sm,
    Space.page,
    0,
  );
  static const _titleToSubtitle = 4.0;
  static const _barToSubtitle = 8.0;
  static const _subtitleToSort = 8.5;
  static const _sortToList = 14.5;
  static const _cardGap = 12.5;
  static const _listBottom = 24.0;

  static int _byRecent(Applicant a, Applicant b) {
    final t = b.createdAt.compareTo(a.createdAt);
    return t != 0 ? t : a.id.compareTo(b.id);
  }

  static int _byMatch(Applicant a, Applicant b) {
    final m = b.match.compareTo(a.match);
    return m != 0 ? m : _byRecent(a, b);
  }

  void _reload() => ref.invalidate(applicantsProvider(widget.postId));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final result = ref.watch(applicantsProvider(widget.postId));
    final list = result.value;
    final now = ref.watch(clockProvider)();
    final perPost = widget.postId != null;

    String? postTitle;
    if (perPost) {
      final posts = ref.watch(myPostsProvider).value ?? const [];
      postTitle = posts.where((p) => p.id == widget.postId).firstOrNull?.title;
      postTitle ??= list?.firstOrNull?.postTitle;
    }
    final count = list == null ? null : l.c6Count(list.length);
    final subtitle = count == null
        ? null
        : postTitle == null
        ? count
        : l.c6PostCount(isolate(postTitle), count);
    final subtitleText = subtitle == null
        ? null
        : Text(
            subtitle,
            style: type.pageSubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );

    final header = perPost
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TopBar(title: l.c6Title, onBack: widget.onBack),
              if (subtitleText != null) ...[
                const SizedBox(height: _barToSubtitle),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  child: subtitleText,
                ),
              ],
            ],
          )
        : Padding(
            padding: _tabHeaderPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(l.c6Title, style: type.pageTitle),
                ),
                if (subtitleText != null) ...[
                  const SizedBox(height: _titleToSubtitle),
                  subtitleText,
                ],
              ],
            ),
          );

    final Widget body;
    if (list == null && result.hasError) {
      body = _centered(LoadFailure(error: result.error!, onRetry: _reload));
    } else if (list == null) {
      body = const Center(child: LoadingDots());
    } else if (list.isEmpty) {
      body = _centered(
        StateView(
          badge: const StateTile(icon: LucideIcons.users),
          title: l.c6EmptyTitle,
          text: l.c6EmptyText,
        ),
      );
    } else {
      final sorted = [...list]
        ..sort(_sort == _Sort.match ? _byMatch : _byRecent);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: _subtitleToSort),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: SegmentedControl<_Sort>(
              segments: [
                Segment(_Sort.match, l.c6SortMatch),
                Segment(_Sort.recent, l.c6SortRecent),
              ],
              value: _sort,
              onChanged: (s) => setState(() => _sort = s),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _reload();
                await ref.read(applicantsProvider(widget.postId).future);
              },
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.page,
                  _sortToList,
                  Space.page,
                  _listBottom,
                ),
                children: [
                  for (final a in sorted) ...[
                    ApplicantCard(
                      key: ValueKey('applicant-${a.id}'),
                      applicant: a,
                      now: now,
                      showPost: !perPost,
                      onOpen: () => widget.onOpen(a),
                    ),
                    const SizedBox(height: _cardGap),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _centered(Widget child) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.page),
      child: child,
    ),
  );
}

/// One candidate: initials, name (« Nouveau » until opened), studies, when,
/// match, a few skills, « Voir le profil complet ».
class ApplicantCard extends StatelessWidget {
  const ApplicantCard({
    super.key,
    required this.applicant,
    required this.now,
    required this.onOpen,
    this.showPost = false,
  });

  final Applicant applicant;
  final DateTime now;
  final VoidCallback onOpen;

  /// All posts (the tab): say which post it is for.
  final bool showPost;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 15, 15);
  static const _avatar = 48.0;
  static const _avatarGap = 12.0;
  static const _pillHeight = 26.0;
  static const _nameToPill = 8.0;
  static const _matchGap = 10.0;
  static const _studiesToWhen = 3.0;
  static const _rowToChips = 11.5;
  static const _chipGap = 6.5;
  static const _chipsToButton = 12.5;
  static const _maxChips = 3;
  static const _buttonHeight = 44.0;
  static const _buttonIcon = 15.5;

  /// The post's skills the student has first, then the others.
  static List<String> skillsShown(Applicant a) {
    final matched = [
      for (final s in a.skills)
        if (a.postSkills.contains(s)) s,
    ];
    final others = [
      for (final s in a.skills)
        if (!a.postSkills.contains(s)) s,
    ];
    return [...matched, ...others].take(_maxChips).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final a = applicant;
    final studies = [
      studiesOf(l, a.field, a.year, lang),
      universityShort(a.university, lang),
    ].where((s) => s.isNotEmpty).join(' · ');
    final ago = Fmt.ago(l, a.createdAt, now);
    final when = showPost
        ? l.c6ForPost(isolate(a.postTitle), ago)
        : Fmt.upperFirst(ago);
    final chips = skillsShown(a);

    final Widget? statusPill = switch (a.status) {
      ApplicationStatus.sent => Pill(
        l.c6New,
        height: _pillHeight,
        background: c.dangerSoft,
        textStyle: type.tagSmall,
      ),
      ApplicationStatus.viewed => null,
      _ => ApplicationStatusPill(a.status, height: _pillHeight),
    };

    return AppCard(
      radius: Radii.box,
      padding: _padding,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsTile(
                name: a.fullName,
                color: avatarColor(c, a.studentId),
                size: _avatar,
                circle: true,
              ),
              const SizedBox(width: _avatarGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            shortName(a.fullName),
                            style: type.optionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: textDirectionOf(a.fullName),
                          ),
                        ),
                        if (statusPill != null) ...[
                          const SizedBox(width: _nameToPill),
                          statusPill,
                        ],
                      ],
                    ),
                    if (studies.isNotEmpty)
                      Text(
                        studies,
                        style: type.optionText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: _studiesToWhen),
                    Text(
                      when,
                      style: type.timeAgo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _matchGap),
              MatchPill(
                a.match,
                height: _pillHeight,
                textStyle: type.matchSmall,
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: _rowToChips),
            Wrap(
              spacing: _chipGap,
              runSpacing: _chipGap,
              children: [
                for (final s in chips)
                  Pill(
                    Catalog.skill(s, lang),
                    height: _pillHeight,
                    background: c.greenSoft,
                    textStyle: type.tagSmall,
                  ),
              ],
            ),
          ],
          const SizedBox(height: _chipsToButton),
          AppButton(
            label: l.c6SeeProfile,
            icon: LucideIcons.user,
            trailingIcon: LucideIcons.chevronRightDir,
            variant: AppButtonVariant.outline,
            height: _buttonHeight,
            textStyle: type.buttonSmall,
            iconSize: _buttonIcon,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}
