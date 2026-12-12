import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/backend/clock.dart';
import '../../../core/backend/errors.dart';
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
import '../../../core/widgets/initials_tile.dart';
import '../../../core/widgets/labels.dart';
import '../../../core/widgets/load_failure.dart';
import '../../../core/widgets/loading_dots.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/top_bar.dart';
import '../../posts/data/post_repository.dart';
import '../../posts/student/post_card.dart';
import '../data/application_repository.dart';
import '../domain/application.dart';
import '../widgets/application_widgets.dart';

/// C7 « Candidat »: who applied, to which post, their message, skills and
/// languages; « Refuser » / « Accepter ». Opening it marks the application
/// « Vue ». Once accepted, « Voir le contact » (D3).
///
/// « CV joint » (F6) when the student joined one: « Voir » opens it.
///
/// Not in v1 (hidden): the ⋯ menu and « Signaler ou bloquer » (D4), reviews
/// (C9/B13).
class ApplicantScreen extends ConsumerStatefulWidget {
  const ApplicantScreen({
    super.key,
    required this.applicationId,
    required this.onBack,
    required this.onAccepted,
    required this.onSeeContact,
    this.onOpenCv,
  });

  final String applicationId;
  final VoidCallback onBack;

  /// Just accepted: show the student's number (D3).
  final ValueChanged<Applicant> onAccepted;

  /// « Voir le contact » on an application accepted earlier.
  final ValueChanged<Applicant> onSeeContact;

  /// « CV joint » → « Voir » (F6).
  final ValueChanged<Applicant>? onOpenCv;

  @override
  ConsumerState<ApplicantScreen> createState() => _ApplicantScreenState();
}

class _ApplicantScreenState extends ConsumerState<ApplicantScreen>
    with PageNotices<ApplicantScreen> {
  var _busy = false;
  var _markedViewed = false;

  static const _topGap = 8.0;
  static const _headerToPost = 18.0;
  static const _postToMessage = 12.0;
  static const _sectionGap = 19.0;
  static const _labelGap = 10.5;
  static const _buttonGap = 12.5;
  static const _declineFlex = 5;
  static const _acceptFlex = 7;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      applicantsProvider(null),
      (_, next) => _markViewed(next.value),
      fireImmediately: true,
    );
  }

  Applicant? _find(List<Applicant>? list) =>
      list?.where((a) => a.id == widget.applicationId).firstOrNull;

  /// Envoyée → Vue the first time the employer opens it. Not critical: if it
  /// fails (offline), it stays « Nouveau » until the next opening.
  Future<void> _markViewed(List<Applicant>? list) async {
    final a = _find(list);
    if (a == null || a.status != ApplicationStatus.sent || _markedViewed) {
      return;
    }
    _markedViewed = true;
    try {
      await ref.read(applicationRepositoryProvider).markViewed(a.id);
      ref
        ..invalidate(applicantsProvider)
        ..invalidate(myPostsProvider);
    } catch (_) {
      // Shown as new again next time.
    }
  }

  Future<void> _decide(Applicant a, {required bool accept}) async {
    final l = AppLocalizations.of(context);
    final ok = await showConfirmSheet(
      context,
      title: accept ? l.c7AcceptTitle(a.fullName) : l.c7DeclineTitle,
      text: accept ? l.c7AcceptText : l.c7DeclineText,
      confirmLabel: accept ? l.c7AcceptConfirm : l.c7DeclineConfirm,
      cancelLabel: l.commonCancel,
      danger: !accept,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    String? refusal;
    try {
      await ref
          .read(applicationRepositoryProvider)
          .decide(a.id, accept: accept);
      ref
        ..invalidate(applicantsProvider)
        ..invalidate(myPostsProvider)
        ..invalidate(contactProvider(a.id));
      if (!mounted) return;
      if (accept) {
        widget.onAccepted(a);
      } else {
        showMessage(l.c7Declined, icon: LucideIcons.check);
      }
    } on PostFullException {
      refusal = l.c7Full;
    } on PostNotOpenException {
      refusal = l.c7NotOpen;
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (refusal != null && mounted) {
      showMessage(refusal, icon: LucideIcons.triangleAlert);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final result = ref.watch(applicantsProvider(null));
    final a = _find(result.value);
    final header = TopBar(title: l.c7Title, onBack: widget.onBack);

    if (a == null) {
      final Widget body;
      if (result.hasError && !result.hasValue) {
        body = LoadFailure(
          error: result.error!,
          onRetry: () => ref.invalidate(applicantsProvider(null)),
        );
      } else if (result.hasValue) {
        body = Text(
          l.c7NotFound,
          style: type.stateText,
          textAlign: TextAlign.center,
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

    final lang = Localizations.localeOf(context).languageCode;
    final pending =
        a.status == ApplicationStatus.sent ||
        a.status == ApplicationStatus.viewed;
    final Widget? bottom;
    if (pending) {
      bottom = BottomActionBar(
        child: Row(
          children: [
            Expanded(
              flex: _declineFlex,
              child: AppButton(
                label: l.c7Decline,
                icon: LucideIcons.x,
                variant: AppButtonVariant.outline,
                onPressed: _busy ? null : () => _decide(a, accept: false),
              ),
            ),
            const SizedBox(width: _buttonGap),
            Expanded(
              flex: _acceptFlex,
              child: AppButton(
                label: l.c7Accept,
                icon: LucideIcons.check,
                loading: _busy,
                onPressed: _busy ? null : () => _decide(a, accept: true),
              ),
            ),
          ],
        ),
      );
    } else if (a.status == ApplicationStatus.accepted) {
      bottom = BottomActionBar(
        child: AppButton(
          label: l.appSeeContact,
          icon: LucideIcons.phone,
          onPressed: () => widget.onSeeContact(a),
        ),
      );
    } else {
      bottom = null;
    }

    final now = ref.watch(clockProvider)();
    final forPost =
        '${l.c7For(isolate(a.postTitle))} · ${Fmt.ago(l, a.createdAt, now)}';

    return FormPage(
      topGap: _topGap,
      header: header,
      notice: notice,
      bottom: bottom,
      children: [
        _Header(applicant: a),
        const SizedBox(height: _headerToPost),
        InfoLine(LucideIcons.briefcase, forPost),
        if (a.message.isNotEmpty) ...[
          const SizedBox(height: _postToMessage),
          _Message(a.message),
        ],
        const SizedBox(height: _sectionGap),
        SectionLabel(l.c7Skills),
        const SizedBox(height: _labelGap),
        _Chips(applicant: a, lang: lang),
        if (a.hasCv && widget.onOpenCv != null) ...[
          const SizedBox(height: _sectionGap),
          SectionLabel(l.cvAttached),
          const SizedBox(height: _labelGap),
          _CvCard(applicant: a, onOpen: () => widget.onOpenCv!(a)),
        ],
        if (a.bio.isNotEmpty) ...[
          const SizedBox(height: _sectionGap),
          SectionLabel(l.c7About),
          const SizedBox(height: _labelGap),
          Text(
            a.bio,
            style: type.body,
            textDirection: textDirectionOf(a.bio),
            textAlign: startAlign(context),
          ),
        ],
      ],
    );
  }
}

/// The joined CV: its language, « Coordonnées partagées après
/// acceptation », « Voir ».
class _CvCard extends StatelessWidget {
  const _CvCard({required this.applicant, required this.onOpen});

  final Applicant applicant;
  final VoidCallback onOpen;

  static const _padding = EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12);
  static const _tile = 44.0;
  static const _icon = 19.0;
  static const _gap = 12.0;
  static const _button = 44.0;
  static const _buttonWidth = 96.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: Row(
        children: [
          IconTile(
            color: c.segmentTrack,
            size: _tile,
            radius: Radii.rowTile,
            child: Icon(
              LucideIcons.fileText,
              size: _icon,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  applicant.cvFile
                      ? l.cvNameFile
                      : applicant.cvLanguage == 'ar'
                      ? l.cvNameAr
                      : l.cvNameFr,
                  style: type.optionTitle,
                ),
                Text(
                  applicant.cvFile ? l.c7CvFileInfo : l.c7CvInfo,
                  style: type.optionText,
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          AppButton(
            key: const ValueKey('c7-cv'),
            label: l.c7CvView,
            icon: LucideIcons.eye,
            variant: AppButtonVariant.outline,
            width: _buttonWidth,
            height: _button,
            textStyle: type.buttonSmall,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

/// Avatar, full name, studies and university, match (and the decision).
class _Header extends StatelessWidget {
  const _Header({required this.applicant});

  final Applicant applicant;

  static const _avatar = 76.0;
  static const _avatarGap = 14.0;
  static const _nameToStudies = 1.5;
  static const _studiesToPills = 7.0;
  static const _pillHeight = 26.0;
  static const _pillGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final lang = Localizations.localeOf(context).languageCode;
    final a = applicant;
    final studies = [
      studiesOf(l, a.field, a.year, lang),
      if (a.university.isNotEmpty)
        Catalog.labelOf(Catalog.universities, a.university, lang),
    ].where((s) => s.isNotEmpty).join(' · ');
    final decided =
        a.status == ApplicationStatus.accepted ||
        a.status == ApplicationStatus.declined;
    return Row(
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
              Text(
                a.fullName,
                style: type.profileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: textDirectionOf(a.fullName),
                textAlign: startAlign(context),
              ),
              if (studies.isNotEmpty) ...[
                const SizedBox(height: _nameToStudies),
                Text(studies, style: type.pageSubtitle),
              ],
              const SizedBox(height: _studiesToPills),
              Wrap(
                spacing: _pillGap,
                runSpacing: _pillGap,
                children: [
                  MatchPill(
                    a.match,
                    height: _pillHeight,
                    textStyle: type.matchSmall,
                  ),
                  if (decided)
                    ApplicationStatusPill(a.status, height: _pillHeight),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// « Bonjour, … », on a soft blue box.
class _Message extends StatelessWidget {
  const _Message(this.message);

  final String message;

  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15.5, 15, 15.5);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = AppLocalizations.of(context).c7Quote(message);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.infoSoft,
        border: Border.all(color: c.infoLine, width: Sizes.border),
        borderRadius: const BorderRadius.all(Radius.circular(Radii.box)),
      ),
      child: Padding(
        padding: _padding,
        child: Text(
          text,
          style: context.type.message,
          textDirection: textDirectionOf(message),
          textAlign: startAlign(context),
        ),
      ),
    );
  }
}

/// Skills (the post's ones ticked, first) and languages.
class _Chips extends StatelessWidget {
  const _Chips({required this.applicant, required this.lang});

  final Applicant applicant;
  final String lang;

  static const _height = 26.0;
  static const _gap = 8.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final a = applicant;
    final matched = [
      for (final s in a.skills)
        if (a.postSkills.contains(s)) s,
    ];
    final others = [
      for (final s in a.skills)
        if (!a.postSkills.contains(s)) s,
    ];
    return Wrap(
      spacing: _gap,
      runSpacing: _gap,
      children: [
        for (final s in matched)
          Pill(
            Catalog.skill(s, lang),
            height: _height,
            icon: LucideIcons.check,
            background: c.greenTile,
            textStyle: type.pill,
          ),
        for (final s in others)
          Pill(
            Catalog.skill(s, lang),
            height: _height,
            background: c.greenSoft,
            textStyle: type.pill,
          ),
        for (final code in a.languages)
          Pill(
            Catalog.labelOf(Catalog.languages, code, lang),
            height: _height,
            background: c.blueTile,
            textStyle: type.pill,
          ),
      ],
    );
  }
}
