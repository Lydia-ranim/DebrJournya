import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../text/fold.dart';
import '../theme/app_colors.dart';
import '../theme/tokens.dart';
import 'drop_focus.dart';
import 'field_frame.dart';

/// One choice in a [showPickerSheet] list.
@immutable
class PickerOption<T> {
  const PickerOption(this.value, this.label, {this.detail});

  final T value;
  final String label;

  /// Grey second line (the wilaya of a commune).
  final String? detail;
}

/// Bottom sheet to pick one value. [options] gets the search text (empty
/// at first). With [searchHint] there is a search box; with [custom] a
/// « Ajouter « … » » row offers what was typed when the list lacks it.
/// [emptyHint] replaces the empty list (e.g. "type a commune name").
Future<T?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> Function(String query) options,
  T? selected,
  String? searchHint,
  T Function(String text)? custom,
  String? emptyHint,
}) {
  final c = context.colors;
  dropFocus();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _PickerSheet<T>(
      title: title,
      options: options,
      selected: selected,
      searchHint: searchHint,
      custom: custom,
      emptyHint: emptyHint,
    ),
  );
}

class _PickerSheet<T> extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.searchHint,
    required this.custom,
    required this.emptyHint,
  });

  final String title;
  final List<PickerOption<T>> Function(String query) options;
  final T? selected;
  final String? searchHint;
  final T Function(String text)? custom;
  final String? emptyHint;

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  Animation<double>? _opening;

  /// The list for the current search, worked out when the search changes
  /// (not on every frame: the sheet rebuilds at each step of the keyboard
  /// animation, which made long lists lag on small phones).
  late List<PickerOption<T>> _items;
  bool _offerCustom = false;

  static const _handle = Size(40, 4);
  static const _rowPadding = EdgeInsetsDirectional.symmetric(
    horizontal: Space.page,
    vertical: 14,
  );

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Keyboard only once the sheet is up: both animating at once stutters.
    if (widget.searchHint == null || _opening != null) return;
    final opening = ModalRoute.of(context)?.animation;
    _opening = opening ?? kAlwaysCompleteAnimation;
    if (opening == null || opening.isCompleted) {
      _focusSearch();
    } else {
      opening.addStatusListener(_onOpening);
    }
  }

  void _onOpening(AnimationStatus status) {
    if (status.isCompleted) {
      _opening?.removeStatusListener(_onOpening);
      _focusSearch();
    }
  }

  void _focusSearch() {
    if (mounted) _focus.requestFocus();
  }

  void _search() {
    final query = _query.text.trim();
    _items = widget.options(query);
    final folded = foldText(query);
    _offerCustom =
        widget.custom != null &&
        query.isNotEmpty &&
        !_items.any((o) => foldText(o.label) == folded);
  }

  @override
  void dispose() {
    _opening?.removeStatusListener(_onOpening);
    _focus.dispose();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final query = _query.text.trim();
    final items = _items;
    final offerCustom = _offerCustom;
    final height = MediaQuery.sizeOf(context).height * 0.85;

    Widget row({
      required String label,
      String? detail,
      IconData? icon,
      bool selected = false,
      required VoidCallback onTap,
    }) => Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: _rowPadding,
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: Sizes.iconSmall, color: c.textPrimary),
                const SizedBox(width: Space.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: type.chip),
                    if (detail != null) Text(detail, style: type.caption),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  LucideIcons.check,
                  size: Sizes.iconSmall,
                  color: c.brandAccent,
                ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: Space.md),
            Center(
              child: Container(
                width: _handle.width,
                height: _handle.height,
                decoration: BoxDecoration(
                  color: c.fieldBorder,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(Radii.pill),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.page,
                Space.lg,
                Space.page,
                Space.md,
              ),
              child: Semantics(
                header: true,
                child: Text(widget.title, style: type.topTitle),
              ),
            ),
            if (widget.searchHint != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.page,
                  0,
                  Space.page,
                  Space.sm,
                ),
                child: FieldBox(
                  child: Row(
                    children: [
                      const SizedBox(width: Space.lg),
                      Icon(
                        LucideIcons.search,
                        size: Sizes.iconSmall,
                        color: c.textSecondary,
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: TextField(
                          controller: _query,
                          focusNode: _focus,
                          style: type.input,
                          cursorColor: c.textPrimary,
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(_search),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hintText: widget.searchHint,
                            hintStyle: type.input.copyWith(
                              color: c.textSecondary.withValues(alpha: 0.45),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.lg),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: items.isEmpty && !offerCustom
                  ? Padding(
                      padding: const EdgeInsets.all(Space.page),
                      child: Text(
                        query.isEmpty && widget.emptyHint != null
                            ? widget.emptyHint!
                            : l.commonNoResult,
                        style: type.body,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length + (offerCustom ? 1 : 0),
                      separatorBuilder: (_, _) => Divider(
                        height: Sizes.border,
                        thickness: Sizes.border,
                        color: c.line,
                        indent: Space.page,
                        endIndent: Space.page,
                      ),
                      itemBuilder: (context, i) {
                        if (offerCustom && i == 0) {
                          return row(
                            label: l.commonAddCustom(query),
                            icon: LucideIcons.plus,
                            onTap: () =>
                                Navigator.of(context)
                                    .pop(widget.custom!(query)),
                          );
                        }
                        final o = items[i - (offerCustom ? 1 : 0)];
                        return row(
                          label: o.label,
                          detail: o.detail,
                          selected: o.value == widget.selected,
                          onTap: () => Navigator.of(context).pop(o.value),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
