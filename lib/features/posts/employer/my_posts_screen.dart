import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/select_chip.dart';
import '../../../core/widgets/state_view.dart';
import '../../employer/data/employer_repository.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import '../widgets/post_labels.dart';

/// Free employers may keep this many posts open at once (enforced by the
/// server too).
const freeOpenPostLimit = 3;

/// Open posts that count toward [freeOpenPostLimit].
int openPostCount(Iterable<Post> posts) =>
    posts.where((p) => p.status == PostStatus.open && !p.isPast).length;

/// C4 « Mes annonces »: the employer's posts, filtered by status, with
/// their applicants; « Publier » starts a new one (C3).
class MyPostsScreen extends ConsumerStatefulWidget {
  const MyPostsScreen({
    super.key,
    required this.onNewPost,
    required this.onOpenPost,
  });

  final VoidCallback onNewPost;
  final ValueChanged<String> onOpenPost;

  @override
  ConsumerState<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends ConsumerState<MyPostsScreen>
    with PageNotices {
  /// null = « Toutes ».
  PostStatus? _filter;

  /// Under the logo row (BrandFrame): 8 pt, not the mockup's 21 pt from the
  /// status bar, so the list clears « Publier » (same as C6).
  static const _headerPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    Space.sm,
    Space.page,
    0,
  );
  static const _titleToSubtitle = 4.0;
  static const _titleToChips = 11.0;
  static const _chipGap = 8.0;
  static const _chipsToList = 16.5;
  static const _cardGap = 12.5;

  /// Room under the list so the last card can scroll above « Publier ».
  static const _fabRoom = 96.0;

  void _newPost(List<Post>? posts) {
    if (posts != null && openPostCount(posts) >= freeOpenPostLimit) {
      showMessage(
        AppLocalizations.of(context).c4Limit,
        icon: LucideIcons.triangleAlert,
      );
      return;
    }
    widget.onNewPost();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final posts = ref.watch(myPostsProvider);
    final company = ref.watch(myEmployerProfileProvider).value;
    final list = posts.value;
    final hasPosts = list != null && list.isNotEmpty;

    final header = Padding(
      padding: _headerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.c4Title, style: type.pageTitle),
          if (company != null) ...[
            const SizedBox(height: _titleToSubtitle),
            Text(
              company.name,
              style: type.pageSubtitle,
              textDirection: textDirectionOf(company.name),
              textAlign: startAlign(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    Widget body;
    if (list == null && posts.hasError) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: LoadFailure(
            error: posts.error!,
            onRetry: () => ref.invalidate(myPostsProvider),
          ),
        ),
      );
    } else if (list == null) {
      body = const Center(child: LoadingDots());
    } else if (list.isEmpty) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: StateView(
            badge: const StateTile(icon: LucideIcons.clipboardList),
            title: l.c4EmptyTitle,
            text: l.c4EmptyText,
            action: AppButton(
              label: l.c4EmptyAction,
              icon: LucideIcons.plus,
              onPressed: () => _newPost(list),
            ),
          ),
        ),
      );
    } else {
      final shown = [
        for (final p in list)
          if (_filter == null || p.status == _filter) p,
      ];
      body = RefreshIndicator(
        onRefresh: () => ref.refresh(myPostsProvider.future),
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.page,
            _chipsToList,
            Space.page,
            _fabRoom,
          ),
          children: [
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xxxl),
                child: Text(
                  l.c4NoneInFilter,
                  style: type.stateText,
                  textAlign: TextAlign.center,
                ),
              ),
            for (final p in shown) ...[
              _PostCard(
                key: ValueKey('post-${p.id}'),
                post: p,
                onTap: () => widget.onOpenPost(p.id),
              ),
              const SizedBox(height: _cardGap),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      floatingActionButton: hasPosts
          ? _PublishButton(label: l.c4Publish, onPressed: () => _newPost(list))
          : null,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                if (hasPosts) ...[
                  const SizedBox(height: _titleToChips),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: Space.page),
                    child: Row(
                      children: [
                        for (final (status, label) in [
                          (null, l.c4FilterAll(list.length)),
                          (PostStatus.open, l.c4FilterOpen),
                          (PostStatus.filled, l.c4FilterFilled),
                          (PostStatus.closed, l.c4FilterClosed),
                        ]) ...[
                          SelectChip(
                            label: label,
                            selected: _filter == status,
                            check: false,
                            leading: status == null ? LucideIcons.list : null,
                            onTap: () => setState(() => _filter = status),
                          ),
                          const SizedBox(width: _chipGap),
                        ],
                      ],
                    ),
                  ),
                ],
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

/// « + Publier »: the C4 floating button.
class _PublishButton extends StatelessWidget {
  const _PublishButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  static const _height = 60.0;
  static const _radius = 20.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(20, 0, 22, 0);
  static const _icon = 22.0;
  static const _gap = 10.0;

  /// On top of the Scaffold's 16 pt: 20 pt from the nav and the edge.
  static const _margin = EdgeInsetsDirectional.only(end: 4, bottom: 4);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(padding: _margin, child: _button(c));
  }

  Widget _button(AppColors c) {
    return Material(
      color: c.primary,
      elevation: 6,
      shadowColor: c.shadow,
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
              Icon(LucideIcons.plus, size: _icon, color: c.onPrimary),
              const SizedBox(width: _gap),
              Text(
                label,
                style: AppTypography(c).button.copyWith(color: c.onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One post in C4: title and status, schedule, then its applicants.
class _PostCard extends StatelessWidget {
  const _PostCard({super.key, required this.post, required this.onTap});

  final Post post;
  final VoidCallback onTap;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 14.5, 14);
  static const _titleGap = 8.0;
  static const _dividerTop = 10.5;
  static const _dividerBottom = 11.5;
  static const _icon = 19.0;
  static const _iconGap = 8.5;
  static const _titleToSchedule = 3.0;
  static const _pillGap = 9.0;
  static const _chevron = 18.0;
  static const _chevronGap = 10.5;
  static const _runGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final p = post;
    final schedule = Fmt.schedule(l, p.schedule);
    return AppCard(
      onTap: onTap,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      style: type.listTitle,
                      textDirection: textDirectionOf(p.title),
                      textAlign: startAlign(context),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: _titleToSchedule),
                    Text(schedule, style: type.meta),
                  ],
                ),
              ),
              const SizedBox(width: _titleGap),
              PostStatusPill(p.status),
            ],
          ),
          const SizedBox(height: _dividerTop),
          Divider(height: 1, thickness: 1, color: c.line),
          const SizedBox(height: _dividerBottom),
          Row(
            children: [
              // Applicants (and new ones) at the start, places filled at the
              // end; on a narrow screen the parts wrap instead of clipping.
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: _runGap,
                  children: [
                    Wrap(
                      spacing: _pillGap,
                      runSpacing: _runGap,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.users,
                              size: _icon,
                              color: c.textPrimary,
                            ),
                            const SizedBox(width: _iconGap),
                            Flexible(
                              child: Text(
                                l.c4Candidates(p.applicants),
                                style: type.metaStrong,
                              ),
                            ),
                          ],
                        ),
                        if (p.newApplicants > 0)
                          _AlertPill(l.c4New(p.newApplicants)),
                      ],
                    ),
                    if (p.status != PostStatus.closed)
                      Text(
                        l.c4Filled(p.acceptedCount, p.places),
                        style: type.meta,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: _chevronGap),
              Icon(
                LucideIcons.chevronRightDir,
                size: _chevron,
                color: c.textPrimary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Red pill for something new (« 3 nouvelles »).
class _AlertPill extends StatelessWidget {
  const _AlertPill(this.text);

  final String text;

  static const _padding = EdgeInsets.symmetric(horizontal: 10, vertical: 4.5);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: _padding,
      decoration: ShapeDecoration(color: c.alert, shape: const StadiumBorder()),
      child: Text(
        text,
        maxLines: 1,
        style: context.type.chipSmall.copyWith(color: c.onAlert),
      ),
    );
  }
}
