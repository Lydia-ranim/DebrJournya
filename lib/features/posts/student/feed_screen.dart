import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/state_view.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/text_action.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../../student/student_draft.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import 'post_card.dart';

/// B4 « Accueil »: the student's feed — one kind of post, « Pour toi »
/// (fits the free slots, best match first) or « Tout » (newest first), a
/// category and a search. Opens offline from the last saved copy.
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({
    super.key,
    required this.onOpenPost,
    required this.onEditAvailability,
    this.onOpenProfile,
  });

  final ValueChanged<Post> onOpenPost;

  /// The avatar in the greeting opens the « Profil » tab.
  final VoidCallback? onOpenProfile;

  /// « Modifier mes disponibilités » from an empty « Pour toi ».
  final VoidCallback onEditAvailability;

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  var _query = const FeedQuery(kind: PostKind.mission);
  final _search = TextEditingController();
  Timer? _debounce;

  static const _searchDelay = Duration(milliseconds: 300);
  static const _top = 18.5;
  static const _avatar = 44.0;
  static const _avatarGap = 13.0;
  static const _headerToSearch = 16.0;
  static const _searchToKinds = 14.5;
  static const _kindsToTabs = 7.0;
  static const _tabsToCategories = 16.5;
  static const _categoriesToHint = 12.0;
  static const _hintToList = 13.5;
  static const _cardGap = 14.5;
  static const _categoriesInset = EdgeInsetsDirectional.fromSTEB(3, 0, 2.5, 0);
  static const _hintIcon = 13.0;
  static const _hintGap = 9.0;
  static const _statePadding = EdgeInsets.symmetric(vertical: Space.xxl);

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _set(FeedQuery query) => setState(() => _query = query);

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(_searchDelay, () {
      if (mounted) _set(_query.copyWith(search: text.trim()));
    });
  }

  void _reset() {
    _debounce?.cancel();
    _search.clear();
    _set(_query.copyWith(search: '', category: () => null));
  }

  Future<void> _refresh() async {
    ref.invalidate(feedProvider(_query));
    try {
      await ref.read(feedProvider(_query).future);
    } on Object {
      // The list shows the failure itself.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final feed = ref.watch(feedProvider(_query));
    final name = ref.watch(myStudentProfileProvider).value?.fullName ?? '';
    final firstName = name.trim().split(RegExp(r'\s+')).first;

    final controls = <Widget>[
      const SizedBox(height: _top),
      Row(
        children: [
          Semantics(
            button: true,
            label: l.navProfile,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onOpenProfile,
                customBorder: const CircleBorder(),
                child: InitialsTile(
                  name: name,
                  color: c.blueTile,
                  size: _avatar,
                  circle: true,
                  style: type.optionTitle,
                ),
              ),
            ),
          ),
          const SizedBox(width: _avatarGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.b4Hello, style: type.greeting),
                if (firstName.isNotEmpty)
                  Text(
                    firstName,
                    style: type.greetingName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: textDirectionOf(firstName),
                    textAlign: startAlign(context),
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: _headerToSearch),
      SearchField(
        controller: _search,
        hint: l.b4SearchHint,
        clearLabel: l.b4SearchClear,
        onChanged: _onSearch,
      ),
      const SizedBox(height: _searchToKinds),
      SegmentedControl<PostKind>(
        value: _query.kind,
        onChanged: (kind) => _set(_query.copyWith(kind: kind)),
        segments: [
          for (final k in PostKind.values) Segment(k, l.b4Kind(k.name)),
        ],
      ),
      const SizedBox(height: _kindsToTabs),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: UnderlineTabs<bool>(
          value: _query.forYou,
          onChanged: (forYou) => _set(_query.copyWith(forYou: forYou)),
          tabs: [(true, l.b4ForYou), (false, l.b4All)],
        ),
      ),
      const SizedBox(height: _tabsToCategories),
      Padding(
        padding: _categoriesInset,
        child: _Categories(
          value: _query.category,
          onChanged: (category) =>
              _set(_query.copyWith(category: () => category)),
        ),
      ),
      const SizedBox(height: _categoriesToHint),
      Row(
        children: [
          Icon(LucideIcons.sparkles, size: _hintIcon, color: c.textSecondary),
          const SizedBox(width: _hintGap),
          Expanded(
            child: Text(
              _query.forYou ? l.b4HintForYou : l.b4HintAll,
              style: type.feedHint,
            ),
          ),
        ],
      ),
      const SizedBox(height: _hintToList),
    ];

    final result = feed.value;
    final Widget body;
    if (result == null && feed.hasError) {
      body = SliverToBoxAdapter(
        child: Padding(
          padding: _statePadding,
          child: LoadFailure(
            error: feed.error!,
            onRetry: () => ref.invalidate(feedProvider(_query)),
          ),
        ),
      );
    } else if (result == null) {
      body = SliverToBoxAdapter(
        child: SizedBox(
          height: 560,
          child: SkeletonList(label: l.commonLoading),
        ),
      );
    } else if (result.posts.isEmpty) {
      body = SliverToBoxAdapter(
        child: Padding(padding: _statePadding, child: _empty(l)),
      );
    } else {
      body = SliverList.list(
        children: [
          if (result.offline) ...[
            StatusBanner(icon: LucideIcons.wifiOff, message: l.b4Offline),
            const SizedBox(height: _cardGap),
          ],
          for (final p in result.posts) ...[
            PostCard(
              key: ValueKey('post-${p.id}'),
              post: p,
              onOpen: () => widget.onOpenPost(p),
            ),
            const SizedBox(height: _cardGap),
          ],
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.list(children: controls),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.page,
                  0,
                  Space.page,
                  Space.page,
                ),
                sliver: body,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// F « Aucun résultat » (search or category) or « Fil vide ».
  Widget _empty(AppLocalizations l) {
    final search = _query.search.trim();
    if (search.isNotEmpty || _query.category != null) {
      return StateView(
        badge: const StateTile(icon: LucideIcons.search, tone: StateTone.blue),
        title: l.b4NoResultTitle,
        text: search.isNotEmpty
            ? l.b4NoResultSearch(search)
            : l.b4NoResultCategory,
        action: AppButton(
          label: l.b4Reset,
          icon: LucideIcons.slidersHorizontal,
          variant: AppButtonVariant.outline,
          onPressed: _reset,
        ),
      );
    }
    if (_query.forYou) {
      return StateView(
        badge: const StateTile(icon: LucideIcons.calendar),
        title: l.b4EmptyTitle,
        text: l.b4EmptyText,
        action: AppButton(
          label: l.b4EmptyEdit,
          icon: LucideIcons.calendar,
          onPressed: widget.onEditAvailability,
        ),
        secondary: TextAction(
          label: l.b4EmptySeeAll,
          onTap: () => _set(_query.copyWith(forYou: false)),
        ),
      );
    }
    return StateView(
      badge: const StateTile(icon: LucideIcons.calendar),
      title: l.b4EmptyTitle,
      text: l.b4EmptyAllText,
    );
  }
}

/// B4 category tiles: Tout, Service, Événements, Tutorat, Vente. Spread
/// over the width; scroll sideways when they don't fit (large text).
class _Categories extends StatelessWidget {
  const _Categories({required this.value, required this.onChanged});

  final PostCategory? value;
  final ValueChanged<PostCategory?> onChanged;

  static const _items = [
    (null, LucideIcons.layers),
    (PostCategory.service, LucideIcons.briefcase),
    (PostCategory.events, LucideIcons.users),
    (PostCategory.tutoring, LucideIcons.bookOpen),
    (PostCategory.sales, LucideIcons.send),
  ];
  static const _tile = 56.0;
  static const _radius = 18.0;
  static const _labelGap = 6.0;
  static const _minGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: IntrinsicWidth(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, (category, icon)) in _items.indexed) ...[
                  if (i > 0) const SizedBox(width: _minGap),
                  Semantics(
                    button: true,
                    selected: category == value,
                    child: InkWell(
                      onTap: () => onChanged(category),
                      borderRadius: const BorderRadius.all(
                        Radius.circular(_radius),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: _tile,
                            height: _tile,
                            decoration: BoxDecoration(
                              color: category == value ? c.primary : c.surface,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(_radius),
                              ),
                              border: Border.all(
                                color: category == value ? c.primary : c.line,
                              ),
                            ),
                            child: Icon(
                              icon,
                              size: 22,
                              color: category == value
                                  ? c.onPrimary
                                  : c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: _labelGap),
                          Text(
                            l.b4Category(category?.name ?? 'all'),
                            style: category == value
                                ? type.categoryLabelSelected
                                : type.categoryLabel,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
