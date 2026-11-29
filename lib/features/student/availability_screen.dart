import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/matching/week_grid.dart';
import '../../core/text/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/text_action.dart';
import '../../core/widgets/top_bar.dart';
import 'data/student_repository.dart';
import 'preferences_screen.dart' show slotIcons;
import 'student_draft.dart';

/// « Mes disponibilités »: the weekly grid, 7 days × 4 moments, Saturday
/// first. With [initial] it edits a grid for B3 and hands it back through
/// [onPicked]; without, it edits the saved profile and saves it.
class AvailabilityScreen extends ConsumerStatefulWidget {
  const AvailabilityScreen({
    super.key,
    required this.onBack,
    this.initial,
    this.onPicked,
    this.onSaved,
  });

  final VoidCallback onBack;
  final WeekGrid? initial;
  final ValueChanged<WeekGrid>? onPicked;
  final VoidCallback? onSaved;

  @override
  ConsumerState<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends ConsumerState<AvailabilityScreen>
    with PageNotices {
  WeekGrid? _grid;
  bool _saving = false;

  static const _dayColumn = 46.0;
  static const _cellGap = 6.0;
  static const _rowGap = 8.0;
  static const _cell = 44.0;
  static const _cellRadius = 12.0;
  static const _headerIcon = 20.0;

  @override
  void initState() {
    super.initState();
    _grid = widget.initial;
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final grid =
        _grid ?? ref.read(myStudentProfileProvider).value?.availability;
    if (grid == null) return;
    if (grid.bits == 0) {
      showMessage(l.availEmpty);
      return;
    }
    if (widget.onPicked != null) {
      widget.onPicked!(grid);
      return;
    }
    setState(() => _saving = true);
    try {
      final profile = await ref.read(myStudentProfileProvider.future);
      if (profile == null) throw StateError('No profile');
      await ref
          .read(studentRepositoryProvider)
          .save(profile.copyWith(availability: grid));
      ref.invalidate(myStudentProfileProvider);
      if (mounted) widget.onSaved?.call();
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final saved = widget.initial == null
        ? ref.watch(myStudentProfileProvider)
        : null;
    final grid = _grid ?? saved?.value?.availability;
    final failed = grid == null && (saved?.hasError ?? false);

    Widget cell(int day, DaySlot slot) {
      final on = grid!.has(day, slot);
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: l.availCell(Fmt.dayChip(l, day), l.commonSlot(slot.name)),
          excludeSemantics: true,
          child: Material(
            color: on ? c.primary : c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: const BorderRadius.all(
                Radius.circular(_cellRadius),
              ),
              side: on ? BorderSide.none : BorderSide(color: c.fieldBorder),
            ),
            child: InkWell(
              borderRadius: const BorderRadius.all(
                Radius.circular(_cellRadius),
              ),
              onTap: () =>
                  setState(() => _grid = (_grid ?? grid).toggle(day, slot)),
              child: SizedBox(
                height: _cell,
                child: on
                    ? Icon(
                        LucideIcons.check,
                        size: Sizes.iconSmall,
                        color: c.onPrimary,
                      )
                    : null,
              ),
            ),
          ),
        ),
      );
    }

    return FormPage(
      notice: notice,
      topGap: Space.xl,
      header: TopBar(title: l.availTitle, onBack: widget.onBack),
      bottom: BottomActionBar(
        child: AppButton(
          label: l.commonSave,
          loading: _saving,
          onPressed: grid == null || _saving ? null : _save,
        ),
      ),
      children: [
        Text(l.availLead, style: type.formLead),
        const SizedBox(height: Space.xxl),
        if (failed)
          Center(
            child: TextAction(
              label: l.commonRetry,
              onTap: () => ref.invalidate(myStudentProfileProvider),
            ),
          )
        else if (grid == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(width: _dayColumn),
              for (final s in DaySlot.values) ...[
                const SizedBox(width: _cellGap),
                Expanded(
                  child: Column(
                    children: [
                      Icon(
                        slotIcons[s],
                        size: _headerIcon,
                        color: c.textPrimary,
                      ),
                      const SizedBox(height: Space.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l.commonSlot(s.name),
                          style: type.chipSmall,
                          maxLines: 1,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          Fmt.hours(l, s.start, s.end),
                          style: type.caption,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.md),
          for (final day in Fmt.weekOrder) ...[
            Row(
              children: [
                SizedBox(
                  width: _dayColumn,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(Fmt.dayChip(l, day), style: type.chip),
                  ),
                ),
                for (final s in DaySlot.values) ...[
                  const SizedBox(width: _cellGap),
                  cell(day, s),
                ],
              ],
            ),
            const SizedBox(height: _rowGap),
          ],
        ],
      ],
    );
  }
}
