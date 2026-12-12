import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/catalog/catalog.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/icon_tile.dart';
import '../../../core/widgets/labels.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/top_bar.dart';
import '../data/post_repository.dart';
import '../data/suggestion_repository.dart';
import '../domain/post.dart';
import '../widgets/post_labels.dart';

/// C5 « Annonce »: one of the employer's posts, its numbers, the way to its
/// applicants, and « Clôturer » (after a confirmation).
class PostAdminScreen extends ConsumerStatefulWidget {
  const PostAdminScreen({
    super.key,
    required this.postId,
    required this.onBack,
    required this.onSeeCandidates,
    this.onSeeSuggestions,
    this.onEdit,
  });

  final String postId;
  final VoidCallback onBack;
  final VoidCallback onSeeCandidates;

  /// C8 « Candidats suggérés » (shown while the post is open).
  final VoidCallback? onSeeSuggestions;

  /// F4 « Modifier » (C3 on this post); true once saved.
  final Future<bool> Function(Post post)? onEdit;

  @override
  ConsumerState<PostAdminScreen> createState() => _PostAdminScreenState();
}

class _PostAdminScreenState extends ConsumerState<PostAdminScreen>
    with PageNotices {
  bool _closing = false;

  static const _pillHeight = 28.0;
  static const _pillGap = 8.0;
  static const _pillsToTitle = 9.0;
  static const _titleToInfo = 10.0;
  static const _infoToStats = 17.5;
  static const _statGap = 10.0;
  static const _statsToAction = 17.5;
  static const _actionToSummary = 19.5;
  static const _labelToText = 8.0;
  static const _textToTags = 7.5;
  static const _tagGap = 8.0;

  Future<void> _close() async {
    final l = AppLocalizations.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l.c5CloseTitle,
      text: l.c5CloseText,
      confirmLabel: l.c5CloseConfirm,
      cancelLabel: l.commonCancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _closing = true);
    try {
      await ref.read(postRepositoryProvider).close(widget.postId);
      ref.invalidate(myPostsProvider);
      await ref.read(myPostsProvider.future);
      if (mounted) showMessage(l.c5Closed, icon: LucideIcons.lock);
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final posts = ref.watch(myPostsProvider);
    final list = posts.value;
    final post = list?.where((p) => p.id == widget.postId).firstOrNull;
    final header = TopBar(title: l.c5Title, onBack: widget.onBack);

    if (post == null) {
      final Widget body;
      if (list == null && posts.hasError) {
        body = LoadFailure(
          error: posts.error!,
          onRetry: () => ref.invalidate(myPostsProvider),
        );
      } else if (list == null) {
        body = const LoadingDots();
      } else {
        body = Text(
          l.c5NotFound,
          style: context.type.stateText,
          textAlign: TextAlign.center,
        );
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
    final canClose = post.status != PostStatus.closed;
    final candidates = StringBuffer(l.c5CandidatesCount(post.applicants));
    if (post.newApplicants > 0) {
      candidates.write(l.c5CandidatesNew(post.newApplicants));
    }

    return FormPage(
      notice: notice,
      topGap: Space.sm,
      header: header,
      bottom: canClose
          ? BottomActionBar(
              child: Row(
                children: [
                  if (widget.onEdit case final edit?) ...[
                    Expanded(
                      child: AppButton(
                        label: l.c5Edit,
                        icon: LucideIcons.pencil,
                        variant: AppButtonVariant.outline,
                        onPressed: _closing
                            ? null
                            : () async {
                                if (await edit(post) && mounted) {
                                  showMessage(
                                    l.c5Saved,
                                    icon: LucideIcons.circleCheck,
                                  );
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: Space.md),
                  ],
                  Expanded(
                    child: AppButton(
                      label: l.c5Close,
                      icon: LucideIcons.lock,
                      variant: AppButtonVariant.dangerOutline,
                      loading: _closing,
                      onPressed: _closing ? null : _close,
                    ),
                  ),
                ],
              ),
            )
          : null,
      children: [
        Wrap(
          spacing: _pillGap,
          runSpacing: _pillGap,
          children: [
            PostStatusPill(post.status, height: _pillHeight),
            Pill(
              l.postKind(post.kind.name),
              height: _pillHeight,
              textStyle: context.type.pill,
              background: c.surface,
              border: c.fieldBorder,
            ),
          ],
        ),
        const SizedBox(height: _pillsToTitle),
        // At the screen's start edge; its own letters set its direction.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            post.title,
            style: type.pageTitle,
            textDirection: textDirectionOf(post.title),
            textAlign: startAlign(context),
          ),
        ),
        const SizedBox(height: _titleToInfo),
        Wrap(
          spacing: Space.lg,
          runSpacing: Space.xs,
          children: [
            _Info(LucideIcons.calendar, Fmt.schedule(l, post.schedule)),
            _Info(
              LucideIcons.briefcase,
              payText(
                l,
                paid: post.paid,
                amount: post.payAmount,
                unit: post.payUnit,
              ),
            ),
          ],
        ),
        const SizedBox(height: _infoToStats),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Stat(
                '${post.applicants}',
                l.c5StatApplications(post.applicants),
              ),
              const SizedBox(width: _statGap),
              _Stat('${post.newApplicants}', l.c5StatNew(post.newApplicants)),
              const SizedBox(width: _statGap),
              _Stat('${post.acceptedCount}/${post.places}', l.c5StatFilled),
            ],
          ),
        ),
        const SizedBox(height: _statsToAction),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _ActionRow(
                icon: LucideIcons.users,
                tile: c.greenTile,
                title: l.c5SeeCandidates,
                text: candidates.toString(),
                onTap: widget.onSeeCandidates,
              ),
              if (widget.onSeeSuggestions case final open?
                  when post.status == PostStatus.open && !post.isPast) ...[
                Divider(
                  height: Sizes.border,
                  thickness: Sizes.border,
                  color: c.line,
                ),
                _ActionRow(
                  key: const ValueKey('c5-suggestions'),
                  icon: LucideIcons.sparkles,
                  tile: c.blueTile,
                  title: l.c5Suggested,
                  text: switch (ref.watch(suggestionsProvider(post.id))) {
                    AsyncData(:final value) => l.c5SuggestedCount(value.length),
                    _ => l.c5SuggestedLoading,
                  },
                  onTap: open,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: _actionToSummary),
        SectionLabel(l.c5Summary),
        if (post.description.isNotEmpty) ...[
          const SizedBox(height: _labelToText),
          Text(
            post.description,
            style: type.body.copyWith(height: 1.53),
            textDirection: textDirectionOf(post.description),
            textAlign: startAlign(context),
          ),
        ],
        if (post.skills.isNotEmpty || post.languages.isNotEmpty) ...[
          const SizedBox(height: _textToTags),
          Wrap(
            spacing: _tagGap,
            runSpacing: _tagGap,
            children: [
              for (final s in post.skills)
                Pill(
                  Catalog.skill(s, lang),
                  height: 25.5,
                  textStyle: context.type.pill,
                ),
              for (final code in post.languages)
                Pill(
                  Catalog.labelOf(Catalog.languages, code, lang),
                  height: 25.5,
                  textStyle: context.type.pill,
                  background: c.blueTile,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// An icon and a line of text (C5 info row).
class _Info extends StatelessWidget {
  const _Info(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: c.textSecondary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text, style: context.type.meta.copyWith(fontSize: 14.5)),
        ),
      ],
    );
  }
}

/// A number and what it counts (C5 stat cards).
class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Expanded(
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(15, 15, 10, 15),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.tile)),
          border: Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, style: type.statValue),
            ),
            const SizedBox(height: 1.5),
            Text(
              label,
              style: type.optionText.copyWith(
                fontSize: 12.4,
                color: c.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// A tappable row of C5's action card: tile, title, line, chevron.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.icon,
    required this.tile,
    required this.title,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final Color tile;
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 15, 14, 15),
        child: Row(
          children: [
            IconTile(
              color: tile,
              size: 40,
              child: Icon(icon, size: 20, color: c.textPrimary),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: type.optionTitle),
                  Text(text, style: type.optionText),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            Icon(LucideIcons.chevronRightDir, size: 20, color: c.textPrimary),
          ],
        ),
      ),
    );
  }
}
