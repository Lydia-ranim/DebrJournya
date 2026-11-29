import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/backend/errors.dart';
import '../../../core/catalog/catalog.dart';
import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/text/direction.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/info_box.dart';
import '../../../core/widgets/labels.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/top_bar.dart';
import '../../employer/data/employer_repository.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import '../widgets/post_labels.dart';

/// C3 « Aperçu »: the post as students will see it in the feed, a summary,
/// how many students nearby are free at its hours, then « Publier ».
class PostPreviewScreen extends ConsumerStatefulWidget {
  const PostPreviewScreen({
    super.key,
    required this.draft,
    required this.onEdit,
    required this.onPublished,
  });

  final PostDraft draft;

  /// Back to the form (« Modifier »).
  final VoidCallback onEdit;

  /// Published: the new post's id.
  final ValueChanged<String> onPublished;

  @override
  ConsumerState<PostPreviewScreen> createState() => _PostPreviewScreenState();
}

class _PostPreviewScreenState extends ConsumerState<PostPreviewScreen>
    with PageNotices {
  int? _available;
  bool _publishing = false;

  static const _infoToLabel = 14.5;
  static const _labelToCard = 14.5;
  static const _cardToLabel = 14.5;
  static const _summaryToCount = 13.5;
  static const _editWidth = 106.0;
  static const _infoPadding = EdgeInsetsDirectional.fromSTEB(
    17,
    10.5,
    18,
    10.5,
  );
  static const _countPadding = EdgeInsetsDirectional.fromSTEB(17, 13, 18, 13);
  static const _summaryPadding = EdgeInsetsDirectional.fromSTEB(
    15,
    13.5,
    15,
    16,
  );
  static const _rowPadding = EdgeInsets.symmetric(vertical: 10);

  @override
  void initState() {
    super.initState();
    ref
        .read(postRepositoryProvider)
        .availableStudents(widget.draft)
        .then((n) {
          if (mounted) setState(() => _available = n);
        })
        .catchError((Object _) {
          // Offline: the count is a bonus, the preview works without it.
        });
  }

  Future<void> _publish() async {
    final l = AppLocalizations.of(context);
    setState(() => _publishing = true);
    try {
      final id = await ref.read(postRepositoryProvider).create(widget.draft);
      ref.invalidate(myPostsProvider);
      if (mounted) widget.onPublished(id);
    } on PostLimitException {
      if (mounted) showMessage(l.c4Limit, icon: LucideIcons.triangleAlert);
    } on UnpaidNeedsVerificationException {
      if (mounted) {
        showMessage(l.c3UnpaidNeedsVerified, icon: LucideIcons.triangleAlert);
      }
    } on ProfileIncompleteException {
      if (mounted) {
        showMessage(l.previewNeedsCompany, icon: LucideIcons.triangleAlert);
      }
    } on ContactInfoException {
      if (mounted) {
        showMessage(l.commonContactNotAllowed, icon: LucideIcons.triangleAlert);
      }
    } on PostInPastException {
      if (mounted) showMessage(l.c3DateError, icon: LucideIcons.triangleAlert);
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final d = widget.draft;
    final lang = Localizations.localeOf(context).languageCode;
    final company = ref.watch(myEmployerProfileProvider).value;
    final pay = payText(l, paid: d.paid, amount: d.payAmount, unit: d.payUnit);
    final schedule = Fmt.schedule(l, d.schedule);
    final rows = <(String, String)>[
      (l.c3Type, l.postKind(d.kind.name)),
      (l.c3Pay, pay),
      (l.previewWhen, schedule),
      (l.previewPlaces, '${d.places}'),
      if (d.skills.isNotEmpty)
        (
          l.previewSkills,
          [for (final s in d.skills) Catalog.skill(s, lang)].join(', '),
        ),
      if (d.languages.isNotEmpty)
        (
          l.c3Languages,
          [
            for (final code in d.languages)
              Catalog.labelOf(Catalog.languages, code, lang),
          ].join(', '),
        ),
    ];
    final available = _available;

    return FormPage(
      notice: notice,
      topGap: Space.md,
      header: TopBar(title: l.c3Preview, onBack: widget.onEdit),
      bottom: BottomActionBar(
        child: Row(
          children: [
            AppButton(
              label: l.previewEdit,
              width: _editWidth,
              variant: AppButtonVariant.outline,
              onPressed: _publishing ? null : widget.onEdit,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: AppButton(
                label: l.c4Publish,
                loading: _publishing,
                onPressed: _publishing ? null : _publish,
              ),
            ),
          ],
        ),
      ),
      children: [
        InfoBox(
          icon: LucideIcons.eye,
          padding: _infoPadding,
          child: Text(
            l.previewInfo,
            style: type.banner.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: _infoToLabel),
        SectionLabel(l.previewInFeed),
        const SizedBox(height: _labelToCard),
        _FeedCard(
          draft: d,
          employer: company?.name ?? '',
          verified: company?.verified ?? false,
          schedule: schedule,
          pay: pay,
        ),
        const SizedBox(height: _cardToLabel),
        SectionLabel(l.previewSummary),
        const SizedBox(height: _labelToCard),
        AppCard(
          padding: _summaryPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, value) in rows) ...[
                Padding(
                  padding: _rowPadding,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: type.meta),
                      const SizedBox(width: Space.lg),
                      Expanded(
                        child: Text(
                          value,
                          textAlign: TextAlign.end,
                          style: type.metaStrong.copyWith(fontSize: 14.5),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: c.line),
              ],
              const SizedBox(height: Space.md),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: InkWell(
                  onTap: widget.onEdit,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.pencil, size: 15, color: c.textPrimary),
                      const SizedBox(width: 7),
                      Text(
                        l.previewEdit,
                        style: type.action.copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (available != null) ...[
          const SizedBox(height: _summaryToCount),
          InfoBox(
            icon: LucideIcons.users,
            iconSize: 20,
            green: true,
            padding: _countPadding,
            child: available == 0
                ? Text(l.previewAvailableNone, style: type.control)
                : Text.rich(
                    TextSpan(
                      style: type.control,
                      children: [
                        TextSpan(
                          text: l.previewAvailableCount(available),
                          style: type.metaStrong.copyWith(
                            fontSize: type.control.fontSize,
                          ),
                        ),
                        TextSpan(text: ' ${l.previewAvailableRest(available)}'),
                      ],
                    ),
                  ),
          ),
        ],
      ],
    );
  }
}

/// The post as a student sees it in the feed (C3 Aperçu « Dans le fil »).
class _FeedCard extends ConsumerWidget {
  const _FeedCard({
    required this.draft,
    required this.employer,
    required this.verified,
    required this.schedule,
    required this.pay,
  });

  final PostDraft draft;
  final String employer;
  final bool verified;
  final String schedule;
  final String pay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final place = ref.watch(geoProvider).place(draft.communeId, lang);
    Widget info(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: c.textSecondary),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: type.meta.copyWith(fontSize: 14.5))),
      ],
    );
    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 17.5, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            children: [
              Pill(
                l.postKind(draft.kind.name),
                height: 28,
                textStyle: context.type.pill,
                background: c.segmentTrack,
                border: c.line,
              ),
              if (!draft.paid)
                Pill(
                  l.postUnpaidTag,
                  height: 28,
                  textStyle: context.type.pill,
                  background: c.blueTile,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            draft.title,
            style: type.listTitle.copyWith(fontSize: 17.6),
            textDirection: textDirectionOf(draft.title),
            textAlign: startAlign(context),
          ),
          if (employer.isNotEmpty) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                Flexible(
                  child: Text(
                    employer,
                    style: type.meta.copyWith(fontSize: 14),
                    textDirection: textDirectionOf(employer),
                    textAlign: startAlign(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (verified) ...[
                  const SizedBox(width: 6),
                  Icon(
                    LucideIcons.shieldCheck,
                    size: 15,
                    color: c.textSecondary,
                    semanticLabel: l.postVerified,
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 11),
          Wrap(
            spacing: Space.lg,
            runSpacing: Space.xs,
            children: [
              info(LucideIcons.calendar, schedule),
              if (place.isNotEmpty) info(LucideIcons.mapPin, place),
            ],
          ),
          const SizedBox(height: 11),
          Divider(height: 1, thickness: 1, color: c.line),
          const SizedBox(height: 9.5),
          Text(pay, style: type.optionTitle),
        ],
      ),
    );
  }
}
