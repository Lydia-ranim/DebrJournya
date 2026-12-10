import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/backend/clock.dart';
import '../../../core/catalog/catalog.dart';
import '../../../core/geo/geo.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/matching/schedule.dart';
import '../../../core/text/contact_guard.dart';
import '../../../core/text/digits_formatter.dart';
import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/counter_box.dart';
import '../../../core/widgets/drop_focus.dart';
import '../../../core/widgets/field_frame.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/page_notice.dart';
import '../../../core/widgets/picker_sheet.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/select_chip.dart';
import '../../../core/widgets/select_field.dart';
import '../../../core/widgets/text_area.dart';
import '../../../core/widgets/top_bar.dart';
import '../../employer/data/employer_repository.dart';
import '../../../core/backend/errors.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';

/// C3 « Nouvelle annonce »: what, when, where, who. « Aperçu » checks the
/// form and hands the post to the preview ([onPreview]); publishing happens
/// there. The address and commune come from the business profile.
///
/// With [editing] it is F4 « Modifier l'annonce » on a published post: the
/// type is fixed, places can't go below those already accepted, and
/// « Enregistrer » saves at once ([onSaved]).
class NewPostScreen extends ConsumerStatefulWidget {
  const NewPostScreen({
    super.key,
    required this.onBack,
    this.onPreview,
    this.initial,
    this.editing,
    this.onSaved,
  }) : assert((editing == null) != (onPreview == null));

  final VoidCallback onBack;
  final ValueChanged<PostDraft>? onPreview;

  /// Values to start from (a post being re-edited, or a sample).
  final PostDraft? initial;

  /// The published post being edited (F4); its values fill the form.
  final Post? editing;
  final VoidCallback? onSaved;

  @override
  ConsumerState<NewPostScreen> createState() => _NewPostScreenState();
}

enum _Field {
  title,
  category,
  amount,
  when,
  times,
  address,
  commune,
  skills,
  description,
}

class _NewPostScreenState extends ConsumerState<NewPostScreen>
    with PageNotices {
  late PostKind _kind;
  late final TextEditingController _title;
  PostCategory? _category;
  late bool _paid;
  late final TextEditingController _amount;
  late PayUnit _unit;
  late bool _recurring;
  late int _days;
  DateTime? _date;
  DateTime? _until;
  int? _start;
  int? _end;
  late final TextEditingController _address;
  int? _commune;
  late int _places;
  late List<String> _skills;
  late List<String> _languages;
  late final TextEditingController _description;
  bool _verified = false;
  bool _saving = false;
  String? _payNote;
  Map<_Field, String> _errors = const {};
  final _keys = {for (final f in _Field.values) f: GlobalKey()};

  static const _topGap = 12.5;
  static const _gap = 21.0;
  static const _currencyEnd = 16.0;
  static const _columnGap = 12.0;
  static const _chipGap = 8.0;
  static const _runGap = 8.0;
  static const _chipsLabelGap = 9.5;
  static const _amountToWhen = 20.0;
  static const _dayGap = 6.5;
  static const _segmentLabelGap = 8.5;
  static const _segmentToDays = 11.5;
  static const _whenToTimes = 10.5;
  static const _titleMax = 80;
  static const _addressMax = 120;
  static const _descriptionMax = 1000;
  static const _maxSkills = 10;
  static const _maxPlaces = 50;
  static const _maxUntilDays = 60;
  static const _suggestedSkills = 3;
  static const _defaultStart = 8 * 60;

  @override
  void initState() {
    super.initState();
    final d = widget.initial ?? widget.editing?.toDraft();
    _kind = d?.kind ?? PostKind.job;
    _title = TextEditingController(text: d?.title ?? '');
    _category = d?.category;
    _paid = d?.paid ?? true;
    _amount = TextEditingController(
      text: d?.payAmount == null ? '' : Fmt.thousands(d!.payAmount!),
    );
    _unit = d?.payUnit ?? PayUnit.hour;
    final s = d?.schedule;
    _recurring = s == null || s.kind == ScheduleKind.recurring;
    _days = s?.days ?? 0;
    _date = s?.dateStart;
    _until = s?.dateEnd;
    _start = s?.start;
    _end = s?.end;
    _address = TextEditingController(text: d?.address ?? '');
    _commune = d?.communeId;
    _places = d?.places ?? 1;
    _skills = [...?d?.skills];
    _languages = [...?d?.languages];
    _description = TextEditingController(text: d?.description ?? '');
    // The business profile gives the address (new posts) and whether
    // unpaid events are allowed (verified organisers only).
    ref.listenManual(myEmployerProfileProvider, (_, next) {
      final company = next.value;
      if (company == null) return;
      setState(() {
        _verified = company.verified;
        if (widget.initial == null &&
            widget.editing == null &&
            _address.text.isEmpty) {
          _address.text = company.address;
          _commune ??= company.communeId;
        }
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _address.dispose();
    _description.dispose();
    super.dispose();
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  void _clear(_Field f) {
    if (!_errors.containsKey(f)) return;
    setState(() => _errors = {..._errors}..remove(f));
  }

  bool get _unpaidAllowed => _kind == PostKind.event && _verified;

  void _setKind(PostKind kind) => setState(() {
    _kind = kind;
    _payNote = null;
    if (!_unpaidAllowed) _paid = true;
  });

  Future<void> _pickCategory() async {
    final l = AppLocalizations.of(context);
    final value = await showPickerSheet<PostCategory>(
      context,
      title: l.c3CategoryPick,
      selected: _category,
      options: (_) => [
        for (final c in PostCategory.values)
          PickerOption(c, l.postCategory(c.name)),
      ],
    );
    if (value == null) return;
    setState(() {
      _category = value;
      _errors = {..._errors}..remove(_Field.category);
    });
  }

  Future<void> _pickUnit() async {
    final l = AppLocalizations.of(context);
    final value = await showPickerSheet<PayUnit>(
      context,
      title: l.c3PerPick,
      selected: _unit,
      options: (_) => [
        for (final u in PayUnit.values) PickerOption(u, l.postPayUnit(u.name)),
      ],
    );
    if (value != null) setState(() => _unit = value);
  }

  Future<void> _pickDate({required bool until}) async {
    final today = _today();
    final first = until ? (_date ?? today) : today;
    final current = until ? _until : _date;
    dropFocus();
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: current != null && !current.isBefore(first)
          ? current
          : first,
    );
    if (picked == null) return;
    setState(() {
      if (until) {
        _until = picked;
      } else {
        _date = picked;
        final u = _until;
        if (u != null && u.isBefore(picked)) _until = null;
      }
      _errors = {..._errors}..remove(_Field.when);
    });
  }

  Future<void> _pickTime({required bool end}) async {
    final current = end ? _end : _start;
    final fallback = end ? (_start ?? _defaultStart) + 4 * 60 : _defaultStart;
    final minutes = (current ?? fallback) % 1440;
    dropFocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      final value = picked.hour * 60 + picked.minute;
      if (end) {
        _end = value;
      } else {
        _start = value;
      }
      _errors = {..._errors}..remove(_Field.times);
    });
  }

  Future<void> _pickCommune() async {
    final l = AppLocalizations.of(context);
    final geo = ref.read(geoProvider);
    final around = _commune == null ? null : geo.commune(_commune!)?.wilaya;
    final id = await showPickerSheet<int>(
      context,
      title: l.c3CommunePick,
      selected: _commune,
      searchHint: l.c1CommuneHint,
      emptyHint: l.c3CommuneEmpty,
      options: (q) => [
        for (final c
            in q.isEmpty
                ? (around == null ? const <Commune>[] : geo.communesOf(around))
                : geo.search(q))
          PickerOption(
            c.id,
            c.name(_lang),
            detail: geo.wilaya(c.wilaya)?.name(_lang),
          ),
      ],
    );
    if (id == null) return;
    setState(() {
      _commune = id;
      _errors = {..._errors}..remove(_Field.commune);
    });
  }

  Future<void> _addSkill() async {
    final l = AppLocalizations.of(context);
    if (_skills.length >= _maxSkills) {
      showMessage(l.b2Max);
      return;
    }
    final value = await showPickerSheet<String>(
      context,
      title: l.c3SkillsPick,
      searchHint: l.b2SearchHint,
      custom: Catalog.custom,
      options: (q) => [
        for (final s in Catalog.search(Catalog.skills, q))
          if (!_skills.contains(s.key)) PickerOption(s.key, s.label(_lang)),
      ],
    );
    if (value == null || _skills.contains(value)) return;
    if (Catalog.isCustom(value) && ContactGuard.hasContact(value)) {
      showMessage(l.commonContactNotAllowed, icon: LucideIcons.triangleAlert);
      return;
    }
    setState(() {
      _skills = [..._skills, value];
      _errors = {..._errors}..remove(_Field.skills);
    });
  }

  void _toggleSkill(String key) {
    final l = AppLocalizations.of(context);
    if (_skills.contains(key)) {
      setState(() => _skills = [..._skills]..remove(key));
    } else if (_skills.length >= _maxSkills) {
      showMessage(l.b2Max);
    } else {
      setState(() => _skills = [..._skills, key]);
    }
  }

  DateTime _today() {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  /// The skills shown as chips: the category's first few, then the others
  /// that were picked.
  List<String> _skillChips() {
    final group = switch (_category) {
      PostCategory.service => 'service',
      PostCategory.events => 'events',
      PostCategory.tutoring => 'tutoring',
      PostCategory.sales => 'tech',
      PostCategory.other || null => null,
    };
    final suggested = [
      for (final g in Catalog.skillGroups)
        if (g.title.key == group)
          for (final s in g.skills.take(_suggestedSkills)) s.key,
    ];
    return [
      ...suggested,
      for (final s in _skills)
        if (!suggested.contains(s)) s,
    ];
  }

  PostDraft? _validate() {
    final l = AppLocalizations.of(context);
    final title = _title.text.trim();
    final address = _address.text.trim();
    final description = _description.text.trim();
    final amount = GroupedDigitsFormatter.parse(_amount.text);
    final today = _today();
    String? when;
    if (_recurring) {
      if (_days == 0) when = l.c3DaysError;
    } else if (_date == null || _date!.isBefore(today)) {
      when = l.c3DateError;
    } else if (_until != null &&
        (_until!.isBefore(_date!) ||
            _until!.difference(_date!).inDays > _maxUntilDays)) {
      when = l.c3DateUntilError;
    }
    final errors = <_Field, String>{
      if (title.length < 3)
        _Field.title: l.c3TitleError
      else if (ContactGuard.hasContact(title))
        _Field.title: l.commonContactNotAllowed,
      if (_category == null) _Field.category: l.commonPickRequired,
      if (_paid && (amount == null || amount == 0))
        _Field.amount: l.c3AmountError,
      _Field.when: ?when,
      if (_start == null || _end == null)
        _Field.times: l.commonPickRequired
      else if (_start == _end)
        _Field.times: l.c3TimesError,
      if (address.length < 3)
        _Field.address: l.c1AddressError
      else if (ContactGuard.hasContact(address))
        _Field.address: l.commonContactNotAllowed,
      if (_commune == null) _Field.commune: l.commonPickRequired,
      if (description.length < 10)
        _Field.description: l.c3DescriptionError
      else if (ContactGuard.hasContact(description))
        _Field.description: l.commonContactNotAllowed,
    };
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      final first = _Field.values.firstWhere(errors.containsKey);
      final target = _keys[first]!.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: const Duration(milliseconds: 250),
        );
      }
      return null;
    }
    return PostDraft(
      kind: _kind,
      title: title,
      category: _category!,
      paid: _paid,
      payAmount: _paid ? amount : null,
      payUnit: _paid ? _unit : null,
      schedule: _recurring
          ? Schedule.recurring(days: _days, start: _start!, end: _end!)
          : Schedule.once(
              date: _date!,
              until: _until,
              start: _start!,
              end: _end!,
            ),
      communeId: _commune!,
      address: address,
      places: _places,
      skills: _skills,
      languages: [
        for (final lang in Catalog.languages)
          if (_languages.contains(lang.key)) lang.key,
      ],
      description: description,
    );
  }

  void _preview() {
    final draft = _validate();
    if (draft != null) widget.onPreview?.call(draft);
  }

  Future<void> _save() async {
    final post = widget.editing!;
    final draft = _validate();
    if (draft == null || _saving) return;
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    String? problem;
    try {
      await ref.read(postRepositoryProvider).update(post.id, draft);
      ref.invalidate(myPostsProvider);
      if (mounted) widget.onSaved?.call();
    } on PostHasAcceptedException {
      problem = l.c3LockedAfterAccept;
    } on PlacesBelowAcceptedException {
      problem = l.c3PlacesBelowAccepted(post.acceptedCount);
    } on UnpaidNeedsVerificationException {
      problem = l.c3UnpaidNeedsVerified;
    } on ContactInfoException {
      problem = l.commonContactNotAllowed;
    } on PostInPastException {
      problem = l.c3DateError;
    } on PostNotOpenException {
      problem = l.c3EditClosed;
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (problem != null && mounted) {
      showMessage(problem, icon: LucideIcons.triangleAlert);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final geo = ref.watch(geoProvider);
    final editing = widget.editing;

    Widget keyed(_Field f, Widget child) =>
        KeyedSubtree(key: _keys[f], child: child);

    Widget dateBox({required bool until}) {
      final value = until ? _until : _date;
      return SelectField(
        label: until ? l.c3DateUntil : l.c3Date,
        hint: l.commonChoose,
        value: value == null ? null : Fmt.weekdayDate(l, value),
        leadingIcon: LucideIcons.calendar,
        chevron: false,
        onTap: () => _pickDate(until: until),
      );
    }

    Widget timeBox({required bool end}) {
      final value = end ? _end : _start;
      return SelectField(
        label: end ? l.c3End : l.c3Start,
        hint: '--:--',
        value: value == null ? null : Fmt.clock(value),
        leadingIcon: LucideIcons.clock,
        chevron: false,
        onTap: () => _pickTime(end: end),
      );
    }

    return FormPage(
      notice: notice,
      topGap: _topGap,
      header: TopBar(
        title: editing == null ? l.c3Title : l.c3EditTitle,
        onBack: widget.onBack,
      ),
      bottom: BottomActionBar(
        child: editing == null
            ? AppButton(
                label: l.c3Preview,
                icon: LucideIcons.eye,
                onPressed: _preview,
              )
            : AppButton(
                label: l.commonSave,
                icon: LucideIcons.check,
                loading: _saving,
                onPressed: _save,
              ),
      ),
      children: [
        FieldFrame(
          label: l.c3Type,
          labelGap: _segmentLabelGap,
          child: SegmentedControl<PostKind>(
            value: _kind,
            onChanged: _setKind,
            onDisabledTap: (_) => showMessage(l.c3KindLocked),
            segments: [
              for (final k in PostKind.values)
                Segment(
                  k,
                  l.postKind(k.name),
                  enabled: editing == null || k == _kind,
                ),
            ],
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.title,
          AppTextField(
            label: l.c3TitleLabel,
            controller: _title,
            hint: l.c3TitleHint,
            error: _errors[_Field.title],
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(_titleMax)],
            onChanged: (_) => _clear(_Field.title),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.category,
          SelectField(
            label: l.c3Category,
            hint: l.commonChoose,
            value: _category == null ? null : l.postCategory(_category!.name),
            error: _errors[_Field.category],
            onTap: _pickCategory,
          ),
        ),
        const SizedBox(height: _gap),
        FieldFrame(
          label: l.c3Pay,
          labelGap: _segmentLabelGap,
          helper: _payNote,
          child: SegmentedControl<bool>(
            value: _paid,
            onChanged: (paid) => setState(() {
              _paid = paid;
              _payNote = null;
              _errors = {..._errors}..remove(_Field.amount);
            }),
            onDisabledTap: (_) => setState(
              () => _payNote = _kind == PostKind.event
                  ? l.c3UnpaidNeedsVerified
                  : l.c3UnpaidEventsOnly,
            ),
            segments: [
              Segment(true, l.c3Paid),
              Segment(false, l.postUnpaid, enabled: _unpaidAllowed),
            ],
          ),
        ),
        if (_paid) ...[
          const SizedBox(height: _gap),
          keyed(
            _Field.amount,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: AppTextField(
                    label: l.c3Amount,
                    controller: _amount,
                    forceLtr: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [GroupedDigitsFormatter()],
                    suffix: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: _currencyEnd,
                      ),
                      child: Text(l.commonCurrency, style: type.inputPrefix),
                    ),
                    error: _errors[_Field.amount],
                    onChanged: (_) => _clear(_Field.amount),
                  ),
                ),
                const SizedBox(width: _columnGap),
                Expanded(
                  flex: 2,
                  child: SelectField(
                    label: l.c3Per,
                    value: l.postPayUnit(_unit.name),
                    onTap: _pickUnit,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: _amountToWhen),
        keyed(
          _Field.when,
          FieldFrame(
            label: l.c3When,
            labelGap: _segmentLabelGap,
            error: _errors[_Field.when],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedControl<bool>(
                  value: _recurring,
                  onChanged: (recurring) => setState(() {
                    _recurring = recurring;
                    _errors = {..._errors}..remove(_Field.when);
                  }),
                  segments: [
                    Segment(false, l.c3Once),
                    Segment(true, l.c3Recurring),
                  ],
                ),
                const SizedBox(height: _segmentToDays),
                if (_recurring)
                  Wrap(
                    spacing: _dayGap,
                    runSpacing: _dayGap,
                    children: [
                      for (final day in Fmt.weekOrder)
                        SelectChip(
                          label: Fmt.dayChip(l, day),
                          selected: _days & (1 << day) != 0,
                          onTap: () => setState(() {
                            _days ^= 1 << day;
                            _errors = {..._errors}..remove(_Field.when);
                          }),
                        ),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: dateBox(until: false)),
                      const SizedBox(width: _columnGap),
                      Expanded(child: dateBox(until: true)),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _whenToTimes),
        keyed(
          _Field.times,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: timeBox(end: false)),
                  const SizedBox(width: _columnGap),
                  Expanded(child: timeBox(end: true)),
                ],
              ),
              if (_errors[_Field.times] != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: Space.sm),
                  child: Text(
                    _errors[_Field.times]!,
                    style: type.caption.copyWith(color: c.danger),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.address,
          AppTextField(
            label: l.c3Address,
            controller: _address,
            hint: l.c1AddressHint,
            leadingIcon: LucideIcons.mapPin,
            helper: l.c3AddressHelper,
            error: _errors[_Field.address],
            inputFormatters: [LengthLimitingTextInputFormatter(_addressMax)],
            onChanged: (_) => _clear(_Field.address),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.commune,
          SelectField(
            label: l.c3Commune,
            hint: l.commonChoose,
            value: _commune == null
                ? null
                : geo.placeWithWilaya(_commune!, _lang),
            error: _errors[_Field.commune],
            onTap: _pickCommune,
          ),
        ),
        const SizedBox(height: _gap),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.c3Places, style: type.fieldLabel),
                  Text(l.c3PlacesHint, style: type.optionText),
                ],
              ),
            ),
            const SizedBox(width: _columnGap),
            CounterBox(
              value: _places,
              min: math.max(1, editing?.acceptedCount ?? 0),
              max: _maxPlaces,
              lessLabel: l.c3Less,
              moreLabel: l.c3More,
              onChanged: (v) => setState(() => _places = v),
            ),
          ],
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.skills,
          FieldFrame(
            label: l.c3Skills,
            labelGap: _chipsLabelGap,
            error: _errors[_Field.skills],
            child: Wrap(
              spacing: _chipGap,
              runSpacing: _runGap,
              children: [
                for (final s in _skillChips())
                  SelectChip(
                    label: Catalog.skill(s, _lang),
                    selected: _skills.contains(s),
                    onTap: () => _toggleSkill(s),
                  ),
                SelectChip(
                  label: l.c3AddSkill,
                  selected: false,
                  showAdd: true,
                  onTap: _addSkill,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _gap),
        FieldFrame(
          label: l.c3Languages,
          labelGap: _chipsLabelGap,
          child: Wrap(
            spacing: _chipGap,
            runSpacing: _runGap,
            children: [
              for (final lang in Catalog.languages)
                SelectChip(
                  label: lang.label(_lang),
                  selected: _languages.contains(lang.key),
                  onTap: () => setState(() {
                    _languages = _languages.contains(lang.key)
                        ? ([..._languages]..remove(lang.key))
                        : [..._languages, lang.key];
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.description,
          TextArea(
            label: l.c3Description,
            controller: _description,
            maxLength: _descriptionMax,
            hint: l.c3DescriptionHint,
            error: _errors[_Field.description],
            onChanged: (_) => _clear(_Field.description),
          ),
        ),
      ],
    );
  }
}
