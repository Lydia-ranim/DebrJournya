import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/state_view.dart';
import '../../../core/widgets/top_bar.dart';
import '../../applications/widgets/application_widgets.dart';
import '../data/suggestion_repository.dart';
import '../domain/suggestion.dart';
import '../student/post_card.dart';

/// C8 « Suggestions »: students within 30 km who are free on the post's
/// slots and haven't applied, best match first, each with « Inviter à
/// postuler ». Only a first name + initial, studies, commune and the match
/// are shown (CLAUDE.md §3: never a student's exact place).
class SuggestionsScreen extends ConsumerStatefulWidget {
  const SuggestionsScreen({
    super.key,
    required this.postId,
    required this.onBack,
  });

  final String postId;
  final VoidCallback onBack;

  @override
  ConsumerState<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends ConsumerState<SuggestionsScreen>
    with PageNotices<SuggestionsScreen> {
  /// Students invited from this screen (shown at once, before a refresh).
  final _invited = <String>{};
  final _sending = <String>{};

  static const _leadPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    Space.sm,
    Space.page,
    Space.md,
  );
  static const _listPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    0,
    Space.page,
    Space.xxl,
  );
  static const _cardGap = 11.0;

  Future<void> _invite(SuggestedStudent s) async {
    final l = AppLocalizations.of(context);
    setState(() => _sending.add(s.studentId));
    try {
      await ref
          .read(suggestionRepositoryProvider)
          .invite(widget.postId, s.studentId);
      if (!mounted) return;
      setState(() => _invited.add(s.studentId));
      showMessage(l.c8InviteSent(s.shortName), icon: LucideIcons.send);
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _sending.remove(s.studentId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(suggestionsProvider(widget.postId));

    final Widget body = switch (list) {
      AsyncData(:final value) when value.isEmpty => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: StateView(
            badge: const StateTile(icon: LucideIcons.users),
            title: l.c8EmptyTitle,
            text: l.c8EmptyText,
          ),
        ),
      ),
      AsyncData(:final value) => ListView.separated(
        padding: _listPadding,
        itemCount: value.length + 1,
        separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 0 : _cardGap),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: _leadPadding.subtract(
                const EdgeInsetsDirectional.symmetric(horizontal: Space.page),
              ),
              child: Text(l.c8Lead, style: context.type.formLead),
            );
          }
          final s = value[i - 1];
          return _SuggestionCard(
            key: ValueKey('c8-${s.studentId}'),
            student: s,
            invited: s.invited || _invited.contains(s.studentId),
            sending: _sending.contains(s.studentId),
            onInvite: () => _invite(s),
          );
        },
      ),
      AsyncError(:final error) when !list.isLoading => Center(
        child: LoadFailure(
          error: error,
          onRetry: () => ref.invalidate(suggestionsProvider(widget.postId)),
        ),
      ),
      _ => const Center(child: LoadingDots()),
    };

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TopBar(title: l.c8Title, onBack: widget.onBack),
                Expanded(child: body),
              ],
            ),
            PageNoticeSlot(notice: notice),
          ],
        ),
      ),
    );
  }
}

/// One student: initials, name, studies · commune, match, free moments and
/// « Inviter à postuler » (or « Invitation envoyée »).
class _SuggestionCard extends ConsumerWidget {
  const _SuggestionCard({
    super.key,
    required this.student,
    required this.invited,
    required this.sending,
    required this.onInvite,
  });

  final SuggestedStudent student;
  final bool invited;
  final bool sending;
  final VoidCallback onInvite;

  static const _padding = EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14);
  static const _avatar = 48.0;
  static const _avatarGap = 12.0;
  static const _pillHeight = 26.0;
  static const _rowGap = 12.0;
  static const _icon = 16.0;
  static const _button = 44.0;
  static const _buttonWidth = 172.0;

  /// Room « Invitation envoyée » / « Inviter à postuler » takes on the row.
  static const _actionWidth = _buttonWidth;

  /// Narrower than this, « Libre … » goes above the button.
  static const _freeMin = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final s = student;
    final studies = studiesOf(l, s.field, s.year, lang);
    final place = ref.watch(geoProvider).commune(s.communeId)?.name(lang) ?? '';
    final line = [studies, place].where((x) => x.isNotEmpty).join(' · ');
    final free = Fmt.freeMoments(l, s.matchingCells);

    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsTile(
                name: s.shortName,
                color: avatarColor(c, s.studentId),
                size: _avatar,
                circle: true,
              ),
              const SizedBox(width: _avatarGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.shortName,
                      style: type.optionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDirectionOf(s.shortName),
                    ),
                    if (line.isNotEmpty)
                      Text(
                        line,
                        style: type.optionText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              MatchPill(
                s.match,
                height: _pillHeight,
                textStyle: type.matchSmall,
              ),
            ],
          ),
          const SizedBox(height: _rowGap),
          LayoutBuilder(
            builder: (context, box) {
              final freeRow = Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Icon(
                      LucideIcons.calendar,
                      size: _icon,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: Text(l.c8Free(free), style: type.meta)),
                ],
              );
              final action = invited
                  ? Container(
                      key: const ValueKey('c8-invited'),
                      height: _button,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: c.segmentTrack,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.check,
                            size: _icon,
                            color: c.textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(l.c8Invited, style: type.buttonSmall),
                        ],
                      ),
                    )
                  : AppButton(
                      key: const ValueKey('c8-invite'),
                      label: l.c8Invite,
                      icon: LucideIcons.sendDir,
                      width: _buttonWidth,
                      height: _button,
                      textStyle: type.buttonSmall,
                      loading: sending,
                      onPressed: sending ? null : onInvite,
                    );
              final roomForText = box.maxWidth - _actionWidth - Space.md;
              // As in the mockup: the text beside the button, wrapping there;
              // stacked only when that would leave it too narrow.
              if (free.isEmpty) {
                return Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: action,
                );
              }
              if (roomForText < _freeMin) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    freeRow,
                    const SizedBox(height: Space.sm),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: action,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: freeRow),
                  const SizedBox(width: Space.md),
                  action,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
