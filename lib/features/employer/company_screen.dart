import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/backend/errors.dart';
import '../../core/catalog/catalog.dart';
import '../../core/geo/geo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/storage/preferences.dart';
import '../../core/text/contact_guard.dart';
import '../../core/text/formatters.dart';
import '../../core/text/fold.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/select_field.dart';
import '../../core/widgets/text_area.dart';
import '../../core/widgets/top_bar.dart';
import '../auth/domain/phone_number.dart';
import 'data/employer_repository.dart';
import 'domain/employer_profile.dart';

/// C1 « Ton entreprise »: the employer's business profile, asked once after
/// A6 and editable later. Saving marks the account ready, then [onDone].
class CompanyScreen extends ConsumerStatefulWidget {
  const CompanyScreen({
    super.key,
    required this.onDone,
    this.onBack,
    this.initial,
    this.editing = false,
  });

  final VoidCallback onDone;
  final VoidCallback? onBack;

  /// Values to start from (the saved profile when editing).
  final EmployerProfile? initial;

  /// « Modifier » from the settings: the button reads « Enregistrer ».
  final bool editing;

  @override
  ConsumerState<CompanyScreen> createState() => _CompanyScreenState();
}

enum _Field { name, activity, wilaya, commune, address, phone, description }

class _CompanyScreenState extends ConsumerState<CompanyScreen>
    with PageNotices {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _description;
  String? _activity;
  int? _wilaya;
  int? _commune;
  Map<_Field, String> _errors = const {};
  bool _saving = false;
  final _keys = {for (final f in _Field.values) f: GlobalKey()};

  static const _gap = 18.5;
  static const _columnGap = 12.0;
  static const _nameMax = 60;
  static const _addressMax = 120;
  static const _descriptionMax = 300;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _name = TextEditingController(text: p?.name ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _phone = TextEditingController(
      text: (p == null || p.phone.isEmpty) ? '' : Fmt.phone(p.phone),
    );
    _description = TextEditingController(text: p?.description ?? '');
    _activity = p?.activity;
    if (p != null && p.communeId != 0) {
      _commune = p.communeId;
      _wilaya = ref.read(geoProvider).commune(p.communeId)?.wilaya;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    _description.dispose();
    super.dispose();
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  void _clear(_Field f) {
    if (!_errors.containsKey(f)) return;
    setState(() => _errors = {..._errors}..remove(f));
  }

  static bool _matches(String query, Iterable<String> names) {
    final q = foldText(query);
    return q.isEmpty || names.any((n) => foldText(n).contains(q));
  }

  String _wilayaLabel(AppLocalizations l, Wilaya w) =>
      l.geoWilayaCode(w.code.toString().padLeft(2, '0'), w.name(_lang));

  Future<void> _pickActivity() async {
    final l = AppLocalizations.of(context);
    final value = await showPickerSheet<String>(
      context,
      title: l.c1ActivityPick,
      selected: _activity,
      options: (q) => [
        for (final a in Catalog.search(Catalog.activities, q))
          PickerOption(a.key, a.label(_lang)),
      ],
    );
    if (value == null) return;
    setState(() {
      _activity = value;
      _errors = {..._errors}..remove(_Field.activity);
    });
  }

  Future<void> _pickWilaya() async {
    final l = AppLocalizations.of(context);
    final geo = ref.read(geoProvider);
    final code = await showPickerSheet<int>(
      context,
      title: l.c1WilayaPick,
      selected: _wilaya,
      searchHint: l.c1WilayaHint,
      options: (q) => [
        for (final w in geo.wilayas)
          if (_matches(q, [w.fr, w.ar]) ||
              w.code.toString() == q.trim() ||
              w.code.toString().padLeft(2, '0') == q.trim())
            PickerOption(w.code, _wilayaLabel(l, w)),
      ],
    );
    if (code == null) return;
    setState(() {
      if (code != _wilaya) _commune = null;
      _wilaya = code;
      _errors = {..._errors}
        ..remove(_Field.wilaya)
        ..remove(_Field.commune);
    });
  }

  Future<void> _pickCommune() async {
    final l = AppLocalizations.of(context);
    final wilaya = _wilaya;
    if (wilaya == null) {
      setState(() => _errors = {..._errors, _Field.commune: l.c1CommuneFirst});
      return;
    }
    final geo = ref.read(geoProvider);
    final id = await showPickerSheet<int>(
      context,
      title: l.c1CommunePick,
      selected: _commune,
      searchHint: l.c1CommuneHint,
      options: (q) => [
        for (final c in geo.communesOf(wilaya))
          if (_matches(q, [c.fr, c.ar])) PickerOption(c.id, c.name(_lang)),
      ],
    );
    if (id == null) return;
    setState(() {
      _commune = id;
      _errors = {..._errors}..remove(_Field.commune);
    });
  }

  bool _validate() {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    final address = _address.text.trim();
    final errors = <_Field, String>{
      if (name.length < 2)
        _Field.name: l.c1NameError
      else if (ContactGuard.hasContact(name))
        _Field.name: l.commonContactNotAllowed,
      if (_activity == null) _Field.activity: l.commonPickRequired,
      if (_wilaya == null) _Field.wilaya: l.commonPickRequired,
      if (_commune == null) _Field.commune: l.commonPickRequired,
      if (address.length < 3)
        _Field.address: l.c1AddressError
      else if (ContactGuard.hasContact(address))
        _Field.address: l.commonContactNotAllowed,
      if (!AlgerianPhone.isValid(_phone.text))
        _Field.phone: l.commonPhoneInvalid,
      if (ContactGuard.hasContact(_description.text))
        _Field.description: l.commonContactNotAllowed,
    };
    setState(() => _errors = errors);
    if (errors.isEmpty) return true;
    final first = _Field.values.firstWhere(errors.containsKey);
    final target = _keys[first]!.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        alignment: 0.2,
        duration: const Duration(milliseconds: 250),
      );
    }
    return false;
  }

  Future<void> _save() async {
    if (!_validate()) return;
    final l = AppLocalizations.of(context);
    final profile = EmployerProfile(
      name: _name.text.trim(),
      activity: _activity!,
      communeId: _commune!,
      address: _address.text.trim(),
      phone: AlgerianPhone.toE164(_phone.text)!,
      description: _description.text.trim(),
      verified: widget.initial?.verified ?? false,
    );
    setState(() => _saving = true);
    try {
      await ref.read(employerRepositoryProvider).save(profile);
      await ref
          .read(sharedPreferencesProvider)
          .setBool(PrefKeys.profileReady, true);
      ref.invalidate(myEmployerProfileProvider);
      if (mounted) widget.onDone();
    } on ContactInfoException {
      if (mounted) {
        showMessage(l.commonContactNotAllowed, icon: LucideIcons.triangleAlert);
      }
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final geo = ref.watch(geoProvider);
    final wilaya = _wilaya == null ? null : geo.wilaya(_wilaya!);
    final commune = _commune == null ? null : geo.commune(_commune!);

    Widget keyed(_Field f, Widget child) =>
        KeyedSubtree(key: _keys[f], child: child);

    return FormPage(
      notice: notice,
      topGap: 14,
      header: TopBar(title: l.c1Title, onBack: widget.onBack),
      bottom: BottomActionBar(
        child: AppButton(
          label: widget.editing ? l.commonSave : l.commonContinue,
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ),
      children: [
        keyed(
          _Field.name,
          AppTextField(
            label: l.c1Name,
            controller: _name,
            error: _errors[_Field.name],
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.organizationName],
            inputFormatters: [LengthLimitingTextInputFormatter(_nameMax)],
            onChanged: (_) => _clear(_Field.name),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.activity,
          SelectField(
            label: l.c1Activity,
            hint: l.commonChoose,
            value: _activity == null
                ? null
                : Catalog.labelOf(Catalog.activities, _activity!, _lang),
            error: _errors[_Field.activity],
            onTap: _pickActivity,
          ),
        ),
        const SizedBox(height: _gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: keyed(
                _Field.wilaya,
                SelectField(
                  label: l.c1Wilaya,
                  hint: l.commonChoose,
                  value: wilaya == null ? null : _wilayaLabel(l, wilaya),
                  error: _errors[_Field.wilaya],
                  onTap: _pickWilaya,
                ),
              ),
            ),
            const SizedBox(width: _columnGap),
            Expanded(
              child: keyed(
                _Field.commune,
                SelectField(
                  label: l.c1Commune,
                  hint: l.commonChoose,
                  value: commune?.name(_lang),
                  error: _errors[_Field.commune],
                  onTap: _pickCommune,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.address,
          AppTextField(
            label: l.c1Address,
            controller: _address,
            hint: l.c1AddressHint,
            leadingIcon: LucideIcons.mapPin,
            error: _errors[_Field.address],
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.streetAddressLine1],
            inputFormatters: [LengthLimitingTextInputFormatter(_addressMax)],
            onChanged: (_) => _clear(_Field.address),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.phone,
          AppTextField(
            label: l.c1Phone,
            controller: _phone,
            prefix: AlgerianPhone.countryCode,
            forceLtr: true,
            keyboardType: TextInputType.phone,
            inputFormatters: const [AlgerianPhoneFormatter()],
            autofillHints: const [AutofillHints.telephoneNumberNational],
            helper: l.c1PhoneHelper,
            error: _errors[_Field.phone],
            onChanged: (_) => _clear(_Field.phone),
          ),
        ),
        const SizedBox(height: _gap),
        keyed(
          _Field.description,
          TextArea(
            label: l.c1Description,
            controller: _description,
            maxLength: _descriptionMax,
            hint: l.c1DescriptionHint,
            error: _errors[_Field.description],
            onChanged: (_) => _clear(_Field.description),
          ),
        ),
      ],
    );
  }
}
