import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/catalog/catalog.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/text/contact_guard.dart';
import '../../core/text/fold.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/drop_focus.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/dashed_button.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/select_chip.dart';
import '../../core/widgets/step_progress.dart';
import '../../core/widgets/top_bar.dart';
import 'student_draft.dart';

/// B2 « Tes compétences » (step 2 of 3): up to 10 skills from the
/// catalogue, or typed by the student.
class StudentSkillsScreen extends ConsumerStatefulWidget {
  const StudentSkillsScreen({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  ConsumerState<StudentSkillsScreen> createState() =>
      _StudentSkillsScreenState();
}

class _StudentSkillsScreenState extends ConsumerState<StudentSkillsScreen>
    with PageNotices {
  static const max = 10;

  late final List<String> _skills;
  final _query = TextEditingController();

  static const _chipGap = 8.5;
  static const _runGap = 8.0;
  static const _leadToSearch = 17.0;
  static const _searchToChosen = 16.0;
  static const _beforeGroup = 18.0;
  static const _labelToChips = 10.5;

  @override
  void initState() {
    super.initState();
    _skills = [...ref.read(studentDraftProvider).skills];
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  void _toggle(String skill) {
    if (_skills.contains(skill)) {
      _change(() => _skills.remove(skill));
    } else if (_skills.length >= max) {
      showMessage(AppLocalizations.of(context).b2Max);
    } else {
      _change(() => _skills.add(skill));
    }
  }

  /// Changes the list and the draft with it (kept on the phone, so closing
  /// the app mid-setup loses nothing).
  void _change(VoidCallback change) {
    setState(change);
    ref
        .read(studentDraftProvider.notifier)
        .update((p) => p.copyWith(skills: List.unmodifiable(_skills)));
  }

  Future<void> _addOwn() async {
    final l = AppLocalizations.of(context);
    if (_skills.length >= max) {
      showMessage(l.b2Max);
      return;
    }
    dropFocus();
    final text = await showAppSheet<String>(
      context,
      builder: (_) => const _CustomSkillSheet(),
    );
    if (text == null) return;
    // Same words as a catalogue skill → pick that one instead.
    final known = Catalog.skills.where(
      (s) => foldText(s.label(_lang)) == foldText(text),
    );
    final value = known.isEmpty ? Catalog.custom(text) : known.first.key;
    final already = _skills.any(
      (s) => foldText(Catalog.skill(s, _lang)) == foldText(text),
    );
    if (!already) _change(() => _skills.add(value));
  }

  void _continue() {
    ref
        .read(studentDraftProvider.notifier)
        .update((p) => p.copyWith(skills: List.unmodifiable(_skills)));
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final query = _query.text;
    final groups = [
      for (final g in Catalog.skillGroups)
        (g.title.label(_lang), Catalog.search(g.skills, query)),
    ].where((g) => g.$2.isNotEmpty).toList();

    return FormPage(
      notice: notice,
      topGap: 11.5,
      header: Column(
        children: [
          TopBar(title: l.b2Title, onBack: widget.onBack),
          const StepProgress(step: 2, total: 3),
        ],
      ),
      bottom: BottomActionBar(
        child: AppButton(label: l.commonContinue, onPressed: _continue),
      ),
      children: [
        Row(
          children: [
            Expanded(child: Text(l.b2Lead, style: type.formLead)),
            const SizedBox(width: Space.md),
            Pill(l.commonCountOf(_skills.length, max)),
          ],
        ),
        const SizedBox(height: _leadToSearch),
        AppTextField(
          label: l.b2Search,
          controller: _query,
          hint: l.b2SearchHint,
          leadingIcon: LucideIcons.search,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
        ),
        if (_skills.isNotEmpty) ...[
          const SizedBox(height: _searchToChosen),
          Wrap(
            spacing: _chipGap,
            runSpacing: _runGap,
            children: [
              for (final s in _skills)
                RemovableChip(
                  label: Catalog.skill(s, _lang),
                  onRemove: () => _change(() => _skills.remove(s)),
                ),
            ],
          ),
        ],
        for (final (title, skills) in groups) ...[
          const SizedBox(height: _beforeGroup),
          SectionLabel(title),
          const SizedBox(height: _labelToChips),
          Wrap(
            spacing: _chipGap,
            runSpacing: _runGap,
            children: [
              for (final s in skills)
                SelectChip(
                  label: s.label(_lang),
                  selected: _skills.contains(s.key),
                  onTap: () => _toggle(s.key),
                ),
            ],
          ),
        ],
        if (groups.isEmpty) ...[
          const SizedBox(height: _beforeGroup),
          Text(l.b2NoMatch, style: type.body),
        ],
        const SizedBox(height: Space.xxl),
        DashedButton(label: l.b2AddOwn, onPressed: _addOwn),
      ],
    );
  }
}

/// Bottom sheet where the student types a skill that isn't in the lists.
class _CustomSkillSheet extends StatefulWidget {
  const _CustomSkillSheet();

  @override
  State<_CustomSkillSheet> createState() => _CustomSkillSheetState();
}

class _CustomSkillSheetState extends State<_CustomSkillSheet> {
  final _text = TextEditingController();
  String? _error;

  static const _maxLength = 40;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final l = AppLocalizations.of(context);
    final text = _text.text.trim();
    final error = text.length < 2
        ? l.b2TooShort
        : (ContactGuard.hasContact(text) ? l.commonContactNotAllowed : null);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        Space.page,
        Space.xxl,
        Space.page,
        Space.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: l.b2AddOwnTitle,
            controller: _text,
            hint: l.b2AddOwnHint,
            error: _error,
            textInputAction: TextInputAction.done,
            inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: Space.xl),
          AppButton(label: l.b2AddOwnButton, onPressed: _submit),
        ],
      ),
    );
  }
}
