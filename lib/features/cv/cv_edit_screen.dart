import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_checkbox.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/load_failure.dart';
import '../../core/widgets/loading_dots.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/text_area.dart';
import '../../core/widgets/top_bar.dart';
import 'cv_widgets.dart';
import 'data/cv_providers.dart';
import 'data/cv_store.dart';
import 'domain/cv.dart';

/// E3 « Aperçu du CV »: the CV as it will print; a tap on a part edits it.
/// What comes from the profile opens the profile; the summary, other
/// experiences and interests are kept on the phone ([CvExtras]). Each change
/// is saved at once (« Enregistré »).
class CvEditScreen extends ConsumerStatefulWidget {
  const CvEditScreen({
    super.key,
    required this.onBack,
    required this.onExport,
    required this.onEditProfile,
    this.initial,
  });

  final VoidCallback onBack;
  final VoidCallback onExport;

  /// The profile edit (name, school, skills…). Throws offline.
  final Future<void> Function() onEditProfile;

  /// A part to open right away (E1 « Ajouter »).
  final CvSection? initial;

  @override
  ConsumerState<CvEditScreen> createState() => _CvEditScreenState();
}

class _CvEditScreenState extends ConsumerState<CvEditScreen>
    with PageNotices<CvEditScreen> {
  static const _hintPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    14,
    Space.page,
    10,
  );
  static const _hintIcon = 15.0;
  static const _hintGap = 8.0;
  static const _sheetPadding = EdgeInsetsDirectional.fromSTEB(
    Space.page,
    Space.page,
    Space.page,
    Space.xxl,
  );
  static const _barGap = 10.0;

  @override
  void initState() {
    super.initState();
    final first = widget.initial;
    if (first != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(first);
      });
    }
  }

  CvExtras get _extras => ref.read(cvExtrasProvider);

  Future<void> _save(CvExtras extras) =>
      ref.read(cvExtrasProvider.notifier).save(extras);

  Future<void> _open(CvSection section) async {
    final l = AppLocalizations.of(context);
    switch (section) {
      case CvSection.profile:
        final text = await _textSheet(
          title: l.cvEditSummary,
          initial: ref.read(cvSourceProvider).value?.profile?.bio ?? '',
          current: _extras.summary,
          maxLength: _summaryMax,
        );
        if (text == null) return;
        final e = _extras;
        await _save(
          CvExtras(
            // Emptied: back to the profile's bio.
            summary: text.trim().isEmpty ? null : text.trim(),
            experiences: e.experiences,
            interests: e.interests,
            language: e.language,
          ),
        );
      case CvSection.interests:
        final text = await _textSheet(
          title: l.cvEditInterests,
          initial: '',
          current: _extras.interests,
          hint: l.cvInterestsHint,
          maxLength: _interestsMax,
        );
        if (text == null) return;
        await _save(_extras.copyWith(interests: text.trim()));
      case CvSection.experience || CvSection.volunteering:
        await _sheet(
          (context) =>
              _ExperiencesSheet(volunteer: section == CvSection.volunteering),
        );
      case CvSection.header || CvSection.education || CvSection.skills:
        final open = await _sheet<bool>(
          (context) =>
              _FromProfileSheet(onOpen: () => Navigator.of(context).pop(true)),
        );
        if (open != true) return;
        try {
          await widget.onEditProfile();
        } catch (e) {
          if (mounted) showFailure(e);
        }
    }
  }

  static const _summaryMax = 300;
  static const _interestsMax = 200;

  Future<T?> _sheet<T>(WidgetBuilder builder) {
    final c = context.colors;
    return showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: c.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: _sheetPadding,
          child: builder(context),
        ),
      ),
    );
  }

  Future<String?> _textSheet({
    required String title,
    required String initial,
    required String? current,
    required int maxLength,
    String? hint,
  }) => _sheet<String>(
    (context) => _TextSheet(
      title: title,
      initial: current ?? initial,
      hint: hint,
      maxLength: maxLength,
    ),
  );

  Future<void> _switchLanguage(String now) =>
      _save(_extras.copyWith(language: now == 'ar' ? 'fr' : 'ar'));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final source = ref.watch(cvSourceProvider);
    final language = cvLanguage(ref, context);

    final Widget body = switch (source) {
      AsyncData(value: CvSource(:final profile?, :final apps)) =>
        SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.page,
            0,
            Space.page,
            Space.xxl,
          ),
          child: CvSheet(
            cv: ownCv(ref, profile, apps, language),
            onSection: _open,
          ),
        ),
      AsyncData() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: StateView(
            badge: const StateTile(icon: LucideIcons.fileText),
            title: l.cvPreviewTitle,
            text: l.cvNeedsProfile,
          ),
        ),
      ),
      AsyncError(:final error) when !source.isLoading => Center(
        child: LoadFailure(
          error: error,
          onRetry: () => ref.invalidate(cvSourceProvider),
        ),
      ),
      _ => const Center(child: LoadingDots()),
    };
    final ready = source.value?.profile != null;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TopBar(
                        title: l.cvPreviewTitle,
                        onBack: widget.onBack,
                        // TopBar leaves 12 pt at the end for actions that
                        // pad themselves (TextAction: 8 pt); plain text
                        // adds the 8 pt to stay on the 20 pt page margin.
                        action: ready
                            ? Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: Space.sm,
                                ),
                                child: Text(
                                  l.cvSaved,
                                  style: type.buttonSmall.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      if (ready)
                        Padding(
                          padding: _hintPadding,
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.pencil,
                                size: _hintIcon,
                                color: c.textSecondary,
                              ),
                              const SizedBox(width: _hintGap),
                              Expanded(
                                child: Text(l.cvTapToEdit, style: type.meta),
                              ),
                            ],
                          ),
                        ),
                      Expanded(child: body),
                    ],
                  ),
                  PageNoticeSlot(notice: notice),
                ],
              ),
            ),
          ),
          if (ready)
            BottomActionBar(
              child: Row(
                children: [
                  RoundIconButton(
                    key: const ValueKey('cv-language'),
                    icon: LucideIcons.languages,
                    tooltip: l.cvLanguage,
                    onPressed: () => _switchLanguage(language),
                  ),
                  const SizedBox(width: _barGap),
                  Expanded(
                    child: AppButton(
                      key: const ValueKey('cv-export'),
                      label: l.cvExport,
                      icon: LucideIcons.download,
                      onPressed: widget.onExport,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Edits one text of the CV; pops the new text, or null when dismissed.
class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.initial,
    required this.maxLength,
    this.hint,
  });

  final String title;
  final String initial;
  final int maxLength;
  final String? hint;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextArea(
          label: widget.title,
          controller: _text,
          maxLength: widget.maxLength,
          hint: widget.hint,
        ),
        const SizedBox(height: Space.xl),
        AppButton(
          key: const ValueKey('cv-sheet-save'),
          label: l.commonSave,
          onPressed: () => Navigator.of(context).pop(_text.text),
        ),
      ],
    );
  }
}

/// « Tes autres expériences »: the ones added by hand (remove, add). Those
/// found through the app come by themselves.
class _ExperiencesSheet extends ConsumerStatefulWidget {
  const _ExperiencesSheet({required this.volunteer});

  final bool volunteer;

  @override
  ConsumerState<_ExperiencesSheet> createState() => _ExperiencesSheetState();
}

class _ExperiencesSheetState extends ConsumerState<_ExperiencesSheet> {
  final _title = TextEditingController();
  final _place = TextEditingController();
  final _period = TextEditingController();
  late var _volunteer = widget.volunteer;
  var _missingTitle = false;

  static const _fieldGap = 14.0;
  static const _rowGap = 6.0;
  static const _removeIcon = 18.0;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _period.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _missingTitle = true);
      return;
    }
    final extras = ref.read(cvExtrasProvider);
    await ref
        .read(cvExtrasProvider.notifier)
        .save(
          extras.copyWith(
            experiences: [
              ...extras.experiences,
              CvExperience(
                title: title,
                place: _place.text.trim(),
                period: _period.text.trim(),
                volunteer: _volunteer,
              ),
            ],
          ),
        );
    if (!mounted) return;
    _title.clear();
    _place.clear();
    _period.clear();
    setState(() => _missingTitle = false);
  }

  Future<void> _remove(int i) async {
    final extras = ref.read(cvExtrasProvider);
    await ref
        .read(cvExtrasProvider.notifier)
        .save(
          extras.copyWith(experiences: [...extras.experiences]..removeAt(i)),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final list = ref.watch(cvExtrasProvider).experiences;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.cvEditExperiences, style: type.cardTitle),
        const SizedBox(height: Space.xs),
        Text(l.cvExperiencesNote, style: type.formLead),
        const SizedBox(height: Space.md),
        for (final (i, e) in list.indexed)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: _rowGap),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title, style: type.action),
                      if (e.place.isNotEmpty || e.period.isNotEmpty)
                        Text(
                          [
                            e.place,
                            e.period,
                          ].where((s) => s.isNotEmpty).join(' · '),
                          style: type.meta,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey('cv-exp-remove-$i'),
                  tooltip: l.cvExpRemove(e.title),
                  onPressed: () => _remove(i),
                  icon: Icon(
                    LucideIcons.x,
                    size: _removeIcon,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: Space.sm),
        AppTextField(
          key: const ValueKey('cv-exp-title'),
          label: l.cvExpTitle,
          hint: l.cvExpTitleHint,
          controller: _title,
          error: _missingTitle ? l.commonPickRequired : null,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_missingTitle) setState(() => _missingTitle = false);
          },
        ),
        const SizedBox(height: _fieldGap),
        AppTextField(
          key: const ValueKey('cv-exp-place'),
          label: l.cvExpPlace,
          hint: l.cvExpPlaceHint,
          controller: _place,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: _fieldGap),
        AppTextField(
          key: const ValueKey('cv-exp-period'),
          label: l.cvExpPeriod,
          hint: l.cvExpPeriodHint,
          controller: _period,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: _fieldGap),
        AppCheckbox(
          value: _volunteer,
          onChanged: (v) => setState(() => _volunteer = v),
          label: Text(l.cvExpVolunteer, style: type.body),
        ),
        const SizedBox(height: Space.xl),
        AppButton(
          key: const ValueKey('cv-exp-add'),
          label: l.cvExpAdd,
          icon: LucideIcons.plus,
          onPressed: _add,
        ),
      ],
    );
  }
}

/// Name, school, skills: they come from the profile, edited there.
class _FromProfileSheet extends StatelessWidget {
  const _FromProfileSheet({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.cvEditFromProfile, style: type.cardTitle),
        const SizedBox(height: Space.xl),
        AppButton(
          key: const ValueKey('cv-open-profile'),
          label: l.cvOpenProfile,
          icon: LucideIcons.pencil,
          onPressed: onOpen,
        ),
      ],
    );
  }
}
