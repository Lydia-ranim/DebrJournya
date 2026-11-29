import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/matching/week_grid.dart';
import '../../core/text/formatters.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/info_box.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/option_card.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/step_progress.dart';
import '../../core/widgets/text_action.dart';
import '../../core/widgets/top_bar.dart';
import 'domain/student_profile.dart';
import 'student_draft.dart';

/// Icon of each part of the day (B3, availability grid).
const slotIcons = {
  DaySlot.morning: LucideIcons.sunrise,
  DaySlot.afternoon: LucideIcons.sun,
  DaySlot.evening: LucideIcons.sunset,
  DaySlot.night: LucideIcons.moon,
};

/// B3 « Tes préférences » (step 3 of 3): work types and preferred moments.
/// The moments fill every day of the availability grid; [onAdjustDays]
/// opens the grid to fine-tune it. « Terminer » saves the whole profile,
/// then [onDone].
class StudentPreferencesScreen extends ConsumerStatefulWidget {
  const StudentPreferencesScreen({
    super.key,
    required this.onBack,
    required this.onDone,
    required this.onAdjustDays,
    this.editing = false,
  });

  final VoidCallback onBack;
  final VoidCallback onDone;
  final Future<WeekGrid?> Function(WeekGrid current) onAdjustDays;

  /// « Modifier le profil »: the button reads « Enregistrer ».
  final bool editing;

  @override
  ConsumerState<StudentPreferencesScreen> createState() =>
      _StudentPreferencesScreenState();
}

class _StudentPreferencesScreenState
    extends ConsumerState<StudentPreferencesScreen>
    with PageNotices {
  late Set<WorkType> _types;
  late WeekGrid _grid;
  bool _saving = false;

  static const _leadToSection = 23.5;
  static const _labelToCards = 11.0;
  static const _cardGap = 10.5;
  static const _tileGap = 12.0;
  static const _sectionGap = 23.5;
  static const _tilesToSummary = 22.5;

  @override
  void initState() {
    super.initState();
    final p = ref.read(studentDraftProvider);
    _types = {...p.workTypes};
    _grid = p.availability;
  }

  /// The grid isn't just "the same moments every day".
  bool get _customDays => _grid != WeekGrid.fromMoments(_grid.moments);

  void _toggleMoment(DaySlot slot) => setState(
    () => _grid = _grid.withSlot(slot, !_grid.moments.contains(slot)),
  );

  Future<void> _adjust() async {
    final grid = await widget.onAdjustDays(_grid);
    if (grid != null && mounted) setState(() => _grid = grid);
  }

  Future<void> _finish() async {
    final l = AppLocalizations.of(context);
    if (_grid.bits == 0) {
      showMessage(l.b3MomentsRequired);
      return;
    }
    final draft = ref.read(studentDraftProvider.notifier);
    draft.update((p) => p.copyWith(workTypes: _types, availability: _grid));
    setState(() => _saving = true);
    try {
      await draft.save();
      if (mounted) widget.onDone();
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _summary(AppLocalizations l) {
    final types = [
      if (_types.contains(WorkType.partTime)) l.b3PartTime,
      if (_types.contains(WorkType.fullTime)) l.b3FullTime,
      if (_types.contains(WorkType.contract)) l.b3Contract,
    ].join(l.fmtListSeparator);
    final moments = _customDays
        ? l.b3CustomDays
        : [
            for (final s in DaySlot.values)
              if (_grid.moments.contains(s)) l.commonSlot(s.name),
          ].join(l.fmtListSeparator);
    return [types, moments].where((t) => t.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final moments = _grid.moments;

    Widget workType(WorkType t, IconData icon, String title, String text) =>
        OptionCard(
          icon: icon,
          title: title,
          description: text,
          selected: _types.contains(t),
          onTap: () => setState(
            () => _types.contains(t) ? _types.remove(t) : _types.add(t),
          ),
        );

    Widget moment(DaySlot s) => MomentTile(
      icon: slotIcons[s]!,
      title: l.commonSlot(s.name),
      subtitle: Fmt.hours(l, s.start, s.end),
      selected: moments.contains(s),
      onTap: () => _toggleMoment(s),
    );

    return FormPage(
      notice: notice,
      topGap: 16,
      header: Column(
        children: [
          TopBar(title: l.b3Title, onBack: widget.onBack),
          const StepProgress(step: 3, total: 3),
        ],
      ),
      bottom: BottomActionBar(
        child: AppButton(
          label: widget.editing ? l.commonSave : l.b3Finish,
          loading: _saving,
          onPressed: _saving ? null : _finish,
        ),
      ),
      children: [
        Text(l.b3Lead, style: type.formLead),
        const SizedBox(height: _leadToSection),
        SectionLabel(l.b3WorkType),
        const SizedBox(height: _labelToCards),
        workType(
          WorkType.partTime,
          LucideIcons.clock,
          l.b3PartTime,
          l.b3PartTimeText,
        ),
        const SizedBox(height: _cardGap),
        workType(
          WorkType.fullTime,
          LucideIcons.briefcase,
          l.b3FullTime,
          l.b3FullTimeText,
        ),
        const SizedBox(height: _cardGap),
        workType(
          WorkType.contract,
          LucideIcons.fileText,
          l.b3Contract,
          l.b3ContractText,
        ),
        const SizedBox(height: _sectionGap),
        SectionLabel(l.b3Moments),
        const SizedBox(height: _labelToCards),
        for (final pair in [
          [DaySlot.morning, DaySlot.afternoon],
          [DaySlot.evening, DaySlot.night],
        ]) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: moment(pair[0])),
                const SizedBox(width: _tileGap),
                Expanded(child: moment(pair[1])),
              ],
            ),
          ),
          if (pair.first == DaySlot.morning) const SizedBox(height: _cardGap),
        ],
        const SizedBox(height: _tilesToSummary),
        InfoBox(
          icon: LucideIcons.sparkles,
          child: _grid.bits == 0
              ? Text(l.b3MomentsRequired, style: type.body)
              : Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${l.b3Summary} ',
                        style: type.body.copyWith(
                          color: type.optionTitle.color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(text: _summary(l)),
                    ],
                  ),
                  style: type.body.copyWith(
                    color: type.optionTitle.color,
                    height: 1.33,
                  ),
                ),
        ),
        const SizedBox(height: Space.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextAction(label: l.b3AdjustDays, onTap: _adjust),
        ),
      ],
    );
  }
}
