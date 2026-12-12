import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/catalog/catalog.dart';
import '../../core/geo/geo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/text/contact_guard.dart';
import '../../core/text/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/field_frame.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/select_chip.dart';
import '../../core/widgets/select_field.dart';
import '../../core/widgets/step_progress.dart';
import '../../core/widgets/text_action.dart';
import '../../core/widgets/text_area.dart';
import '../../core/widgets/top_bar.dart';
import '../auth/domain/phone_number.dart';
import 'student_draft.dart';

/// B1 « Ton profil » (step 1 of 3): who the student is. Fills the
/// [studentDraftProvider]; nothing is sent until B3. [onSkip] (« Plus
/// tard ») is offered on the first setup, [onBack] when editing.
class StudentProfileScreen extends ConsumerStatefulWidget {
  const StudentProfileScreen({
    super.key,
    required this.onNext,
    this.onBack,
    this.onSkip,
  });

  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  @override
  ConsumerState<StudentProfileScreen> createState() =>
      _StudentProfileScreenState();
}

enum _Field { name, phone, university, field, year, city, bio }

class _StudentProfileScreenState extends ConsumerState<StudentProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _bio;
  String? _university;
  String? _field;
  String? _year;
  int? _commune;
  late Set<String> _languages;
  Map<_Field, String> _errors = const {};
  final _keys = {for (final f in _Field.values) f: GlobalKey()};

  static const _gap = 18.5;
  static const _columnGap = 12.0;
  static const _chipGap = 9.0;
  static const _chipRunGap = 8.5;
  static const _nameMax = 60;
  static const _bioMax = 160;

  @override
  void initState() {
    super.initState();
    final p = ref.read(studentDraftProvider);
    _name = TextEditingController(text: p.fullName);
    _phone = TextEditingController(
      text: p.phone.isEmpty ? '' : Fmt.phone(p.phone),
    );
    _bio = TextEditingController(text: p.bio);
    _university = p.university.isEmpty ? null : p.university;
    _field = p.field.isEmpty ? null : p.field;
    _year = p.year.isEmpty ? null : p.year;
    _commune = p.communeId == 0 ? null : p.communeId;
    _languages = {...p.languages};
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _bio.dispose();
    super.dispose();
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  /// A field changed: its error goes and the draft follows at once (it is
  /// kept on the phone, so closing the app mid-setup loses nothing).
  void _edited(_Field f) {
    _sync();
    if (!_errors.containsKey(f)) return;
    setState(() => _errors = {..._errors}..remove(f));
  }

  void _sync() {
    final phone = _phone.text;
    ref
        .read(studentDraftProvider.notifier)
        .update(
          (p) => p.copyWith(
            fullName: _name.text,
            phone: AlgerianPhone.isValid(phone)
                ? AlgerianPhone.toE164(phone)
                : '',
            university: _university,
            field: _field,
            year: _year,
            communeId: _commune,
            languages: {..._languages},
            bio: _bio.text,
          ),
        );
  }

  Future<void> _pickFromCatalog({
    required String title,
    String? searchHint,
    required List<Labeled> list,
    required String? selected,
    required bool allowCustom,
    required void Function(String value) onPicked,
  }) async {
    final value = await showPickerSheet<String>(
      context,
      title: title,
      selected: selected,
      searchHint: searchHint,
      options: (q) => [
        for (final item in Catalog.search(list, q))
          PickerOption(item.key, item.label(_lang)),
      ],
      custom: allowCustom ? Catalog.custom : null,
    );
    if (value != null) {
      setState(() => onPicked(value));
      _sync();
    }
  }

  Future<void> _pickCommune() async {
    final l = AppLocalizations.of(context);
    final geo = ref.read(geoProvider);
    final around = _commune == null ? null : geo.commune(_commune!)?.wilaya;
    final id = await showPickerSheet<int>(
      context,
      title: l.b1CityPick,
      selected: _commune,
      searchHint: l.b1CityHint,
      emptyHint: l.b1CityEmpty,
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
    if (id != null) {
      setState(() {
        _commune = id;
        _errors = {..._errors}..remove(_Field.city);
      });
      _sync();
    }
  }

  void _continue() {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    final errors = <_Field, String>{
      if (name.length < 2)
        _Field.name: l.b1NameError
      else if (ContactGuard.hasContact(name))
        _Field.name: l.commonContactNotAllowed,
      if (!AlgerianPhone.isValid(_phone.text))
        _Field.phone: l.commonPhoneInvalid,
      if (_university == null) _Field.university: l.commonPickRequired,
      if (_field == null) _Field.field: l.commonPickRequired,
      if (_year == null) _Field.year: l.commonPickRequired,
      if (_commune == null) _Field.city: l.commonPickRequired,
      if (ContactGuard.hasContact(_bio.text))
        _Field.bio: l.commonContactNotAllowed,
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
      return;
    }
    ref
        .read(studentDraftProvider.notifier)
        .update(
          (p) => p.copyWith(
            fullName: name,
            phone: AlgerianPhone.toE164(_phone.text),
            university: _university,
            field: _field,
            year: _year,
            communeId: _commune,
            languages: _languages,
            bio: _bio.text.trim(),
          ),
        );
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final geo = ref.watch(geoProvider);

    Widget keyed(_Field f, Widget child) =>
        KeyedSubtree(key: _keys[f], child: child);

    return FormPage(
      topGap: 14,
      header: Column(
        children: [
          TopBar(
            title: l.b1Title,
            onBack: widget.onBack,
            action: widget.onSkip == null
                ? null
                : TextAction(label: l.commonLater, onTap: widget.onSkip),
          ),
          const StepProgress(step: 1, total: 3),
        ],
      ),
      bottom: BottomActionBar(
        child: AppButton(label: l.commonContinue, onPressed: _continue),
      ),
      children: [
        keyed(
          _Field.name,
          AppTextField(
            label: l.b1Name,
            controller: _name,
            error: _errors[_Field.name],
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            inputFormatters: [LengthLimitingTextInputFormatter(_nameMax)],
            onChanged: (_) => _edited(_Field.name),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.phone,
          AppTextField(
            label: l.commonPhoneLabel,
            controller: _phone,
            prefix: AlgerianPhone.countryCode,
            forceLtr: true,
            keyboardType: TextInputType.phone,
            inputFormatters: const [AlgerianPhoneFormatter()],
            autofillHints: const [AutofillHints.telephoneNumberNational],
            helper: l.b1PhoneHelper,
            error: _errors[_Field.phone],
            onChanged: (_) => _edited(_Field.phone),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.university,
          SelectField(
            label: l.b1University,
            hint: l.commonChoose,
            value: _university == null
                ? null
                : Catalog.labelOf(Catalog.universities, _university!, _lang),
            error: _errors[_Field.university],
            onTap: () => _pickFromCatalog(
              title: l.b1UniversityPick,
              searchHint: l.b1UniversityHint,
              list: Catalog.universities,
              selected: _university,
              allowCustom: true,
              onPicked: (v) {
                _university = v;
                _errors = {..._errors}..remove(_Field.university);
              },
            ),
          ),
        ),
        const SizedBox(height: _gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: keyed(
                _Field.field,
                SelectField(
                  label: l.b1Field,
                  hint: l.commonChoose,
                  value: _field == null
                      ? null
                      : Catalog.labelOf(Catalog.fields, _field!, _lang),
                  error: _errors[_Field.field],
                  onTap: () => _pickFromCatalog(
                    title: l.b1FieldPick,
                    searchHint: l.b1FieldHint,
                    list: Catalog.fields,
                    selected: _field,
                    allowCustom: true,
                    onPicked: (v) {
                      _field = v;
                      _errors = {..._errors}..remove(_Field.field);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: _columnGap),
            Expanded(
              child: keyed(
                _Field.year,
                SelectField(
                  label: l.b1Year,
                  hint: l.commonChoose,
                  value: _year == null
                      ? null
                      : Catalog.labelOf(Catalog.studyYears, _year!, _lang),
                  error: _errors[_Field.year],
                  onTap: () => _pickFromCatalog(
                    title: l.b1YearPick,
                    list: Catalog.studyYears,
                    selected: _year,
                    allowCustom: false,
                    onPicked: (v) {
                      _year = v;
                      _errors = {..._errors}..remove(_Field.year);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.city,
          SelectField(
            label: l.b1City,
            hint: l.commonChoose,
            value: _commune == null
                ? null
                : geo.placeWithWilaya(_commune!, _lang),
            error: _errors[_Field.city],
            onTap: _pickCommune,
          ),
        ),
        const SizedBox(height: _gap),
        FieldFrame(
          label: l.b1Languages,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 2),
            child: Wrap(
              spacing: _chipGap,
              runSpacing: _chipRunGap,
              children: [
                for (final lang in Catalog.languages)
                  SelectChip(
                    label: lang.label(_lang),
                    selected: _languages.contains(lang.key),
                    showAdd: true,
                    onTap: () {
                      setState(() {
                        _languages.contains(lang.key)
                            ? _languages.remove(lang.key)
                            : _languages.add(lang.key);
                      });
                      _sync();
                    },
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.bio,
          TextArea(
            label: l.b1Bio,
            controller: _bio,
            maxLength: _bioMax,
            hint: l.b1BioHint,
            error: _errors[_Field.bio],
            onChanged: (_) => _edited(_Field.bio),
          ),
        ),
      ],
    );
  }
}
