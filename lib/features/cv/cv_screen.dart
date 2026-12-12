import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/backend/clock.dart';
import '../../core/catalog/catalog.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/load_failure.dart';
import '../../core/widgets/loading_dots.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/text_action.dart';
import '../applications/domain/application.dart';
import '../student/domain/student_profile.dart';
import '../student/student_draft.dart';
import 'cv_file_card.dart';
import 'cv_widgets.dart';
import 'data/cv_providers.dart';
import 'data/cv_store.dart';
import 'domain/cv.dart';

/// E1 « Mon CV » (student tab): how complete the CV is, « Créer mon CV »
/// (E3), « Mes infos » (the profile) and what the app filled in by itself.
class CvScreen extends ConsumerStatefulWidget {
  const CvScreen({
    super.key,
    required this.onOpen,
    required this.onEditProfile,
    required this.onSetup,
  });

  /// Opens E3, on [CvSection] when « Ajouter » was tapped.
  final ValueChanged<CvSection?> onOpen;

  /// « Mes infos »: the profile edit. Throws offline.
  final Future<void> Function() onEditProfile;

  /// The profile setup, when it was put off.
  final VoidCallback onSetup;

  @override
  ConsumerState<CvScreen> createState() => _CvScreenState();
}

class _CvScreenState extends ConsumerState<CvScreen>
    with PageNotices<CvScreen> {
  var _editing = false;

  static const _padding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    18,
    Space.page,
    Space.xxl,
  );
  static const _cardPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 18);
  static const _thumbToRing = 16.0;
  static const _ringToTitle = 12.0;
  static const _titleToHint = 6.0;
  static const _cardToButtons = 15.0;
  static const _buttonGap = 10.0;
  static const _buttonsToSection = 28.0;
  static const _sectionToList = 8.0;

  Future<void> _editProfile() async {
    if (_editing) return;
    setState(() => _editing = true);
    try {
      await widget.onEditProfile();
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final source = ref.watch(cvSourceProvider);

    final Widget body = switch (source) {
      AsyncData(value: CvSource(:final profile?, :final apps)) => _content(
        l,
        profile,
        apps,
      ),
      AsyncData() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: StateView(
            badge: const StateTile(icon: LucideIcons.fileText),
            title: l.cvTitle,
            text: l.cvNeedsProfile,
            action: AppButton(
              label: l.cvCompleteProfile,
              onPressed: widget.onSetup,
            ),
          ),
        ),
      ),
      // Also while Riverpod retries (it does for ~40 s): no endless loader.
      AsyncValue(:final error?, hasValue: false) => Center(
        child: LoadFailure(
          error: error,
          onRetry: () => ref
            ..invalidate(myStudentProfileProvider)
            ..invalidate(cvSourceProvider),
        ),
      ),
      _ => const Center(child: LoadingDots()),
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.page,
                    21,
                    Space.page,
                    0,
                  ),
                  child: Text(l.cvTitle, style: type.pageTitle),
                ),
                Expanded(child: body),
              ],
            ),
            PageNoticeSlot(notice: notice),
          ],
        ),
      ),
    );
  }

  Widget _content(
    AppLocalizations l,
    StudentProfile profile,
    List<MyApplication> apps,
  ) {
    final type = context.type;
    final extras = ref.watch(cvExtrasProvider);
    final cv = ownCv(ref, profile, apps, cvLanguage(ref, context));
    final fromApp = CvContent.experiencesFrom(
      apps,
      ref.watch(clockProvider)(),
    ).length;
    final progress = CvProgress.of(profile, extras, fromApp);
    final percent = progress.percent;
    final lang = Localizations.localeOf(context).languageCode;
    final school = Catalog.labelOf(
      Catalog.universities,
      profile.university,
      lang,
    );

    final title = percent >= 100
        ? l.cvComplete
        : percent >= 60
        ? l.cvAlmost
        : l.cvStarting;
    final hint = progress.experiences == 0
        ? l.cvHintExperience
        : !progress.skills
        ? l.cvHintSkills
        : !progress.interests
        ? l.cvHintInterests
        : l.cvHintDone;

    return SingleChildScrollView(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: _cardPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CvThumbnail(cv: cv),
                const SizedBox(width: _thumbToRing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CvRing(percent: percent),
                      const SizedBox(height: _ringToTitle),
                      Text(title, style: type.smallCardTitle),
                      const SizedBox(height: _titleToHint),
                      Text(hint, style: type.formLead),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: _cardToButtons),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: AppButton(
                  key: const ValueKey('cv-create'),
                  label: l.cvCreate,
                  icon: LucideIcons.sparkles,
                  onPressed: () => widget.onOpen(null),
                ),
              ),
              const SizedBox(width: _buttonGap),
              Expanded(
                flex: 2,
                child: AppButton(
                  key: const ValueKey('cv-my-info'),
                  label: l.cvMyInfo,
                  icon: LucideIcons.pencil,
                  variant: AppButtonVariant.outline,
                  loading: _editing,
                  onPressed: _editProfile,
                ),
              ),
            ],
          ),
          const SizedBox(height: _buttonsToSection),
          SectionLabel(l.cvAutoFilled),
          const SizedBox(height: _sectionToList),
          _Item(
            done: progress.personal,
            label: l.cvItemPersonal,
            onAdd: _editProfile,
          ),
          _Item(
            done: progress.education,
            label: school.isEmpty
                ? l.cvItemEducationEmpty
                : l.cvItemEducation(school),
            onAdd: _editProfile,
          ),
          _Item(
            done: progress.experiences > 0,
            label: l.cvItemExperiences(fromApp),
            onAdd: () => widget.onOpen(CvSection.experience),
          ),
          _Item(
            done: progress.skills,
            label: l.cvItemSkills(
              profile.skills.length,
              profile.languages.length,
            ),
            onAdd: _editProfile,
          ),
          _Item(
            done: progress.interests,
            label: l.cvItemInterests,
            onAdd: () => widget.onOpen(CvSection.interests),
          ),
          const SizedBox(height: _buttonsToSection),
          SectionLabel(l.cvFileSection),
          const SizedBox(height: _sectionToList + 4),
          CvFileCard(
            onMessage: (message, icon) => showMessage(message, icon: icon),
            onFailure: showFailure,
          ),
        ],
      ),
    );
  }
}

/// One line of « Rempli automatiquement »: a check (or a dashed circle) and,
/// when missing, « Ajouter ».
class _Item extends StatelessWidget {
  const _Item({required this.done, required this.label, required this.onAdd});

  final bool done;
  final String label;
  final VoidCallback onAdd;

  static const _height = 45.0;
  static const _checkToLabel = 12.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final l = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: _height),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: c.line, width: Sizes.border),
        ),
      ),
      child: Row(
        children: [
          CvCheck(done: done),
          const SizedBox(width: _checkToLabel),
          Expanded(child: Text(label, style: type.body)),
          if (!done) TextAction(label: l.cvAdd, onTap: onAdd),
        ],
      ),
    );
  }
}
