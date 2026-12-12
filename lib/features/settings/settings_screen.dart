import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/config/app_info.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/text/direction.dart';
import '../../core/text/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/initials_tile.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/top_bar.dart';
import '../applications/widgets/application_widgets.dart';
import '../auth/data/auth_repository.dart';
import '../auth/data/profile_repository.dart';
import '../employer/data/employer_repository.dart';
import '../help/help_screen.dart';
import '../student/data/student_repository.dart';
import '../student/domain/student_profile.dart';
import '../student/student_draft.dart';
import 'data/account_repository.dart';

enum _Busy { none, editing, signingOut, deleting }

/// D2 « Réglages », the « Profil » (student) and « Entreprise » (employer)
/// tab: who is signed in and « Modifier », the account (its e-mail and
/// password, to change), the language, editing the profile, the free slots (students), signing out, deleting the account
/// (Law 18-07).
///
/// « À propos »: « Aide », « Confidentialité », « Conditions d’utilisation »
/// (D5). Not in v1 (hidden): the notification toggles.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({
    super.key,
    required this.role,
    required this.onEditProfile,
    required this.onLanguage,
    required this.onSignOut,
    this.onAvailability,
    this.onChangeEmail,
    this.onChangePassword,
    this.onHelp,
  });

  final UserRole role;

  /// « Modifier » / « Modifier le profil ». Throws when the profile can't be
  /// loaded; the error is shown here.
  final Future<void> Function() onEditProfile;

  /// « Langue »: A3.
  final VoidCallback onLanguage;

  /// « Se déconnecter », and once the account is deleted.
  final Future<void> Function() onSignOut;

  /// « Mes disponibilités » (students; no row without it).
  final VoidCallback? onAvailability;

  /// « Compte » rows: change the e-mail / the password. Each returns true
  /// once the change is made. No « Compte » group without [onChangeEmail].
  final Future<bool> Function()? onChangeEmail;
  final Future<bool> Function()? onChangePassword;

  /// « À propos » rows: D5 on that tab. No group without it.
  final ValueChanged<HelpTab>? onHelp;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with PageNotices<SettingsScreen> {
  var _busy = _Busy.none;

  static const _topGap = 12.5;
  static const _cardToSection = 13.5;
  static const _sectionToGroup = 12.5;
  static const _groupGap = 12.5;
  static const _groupToFooter = 12.5;

  bool get _student => widget.role == UserRole.student;

  Future<void> _run(_Busy busy, Future<void> Function() action) async {
    if (_busy != _Busy.none) return;
    setState(() => _busy = busy);
    try {
      await action();
    } catch (e) {
      if (mounted) showFailure(e);
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  Future<void> _change(Future<bool> Function() open, String done) async {
    if (await open() && mounted) {
      showMessage(done, icon: LucideIcons.circleCheck);
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final ok = await showConfirmSheet(
      context,
      title: l.d2DeleteTitle,
      text: _student ? l.d2DeleteTextStudent : l.d2DeleteTextEmployer,
      confirmLabel: l.d2DeleteConfirm,
      cancelLabel: l.commonCancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    await _run(_Busy.deleting, () async {
      await ref.read(accountRepositoryProvider).deleteAccount();
      await widget.onSignOut();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final idle = _busy == _Busy.none;
    final user = ref.watch(authRepositoryProvider).currentUser;
    final changeEmail = widget.onChangeEmail;
    final changePassword = widget.onChangePassword;
    final ownPassword = user?.hasPassword ?? false;
    return FormPage(
      topGap: _topGap,
      header: TopBar(title: l.d2Title),
      notice: notice,
      children: [
        _AccountCard(
          role: widget.role,
          editing: _busy == _Busy.editing,
          onEdit: idle ? () => _run(_Busy.editing, widget.onEditProfile) : null,
        ),
        if (user != null && changeEmail != null) ...[
          const SizedBox(height: _cardToSection),
          SectionLabel(l.d2Account),
          const SizedBox(height: _sectionToGroup),
          SettingsGroup(
            children: [
              // A Google account's address belongs to Google.
              SettingsTile(
                icon: LucideIcons.mail,
                label: l.d2Email,
                detail: user.email ?? '',
                value: ownPassword ? null : l.d2SignedInWithGoogle,
                chevron: ownPassword,
                onTap: idle && ownPassword
                    ? () => _change(changeEmail, l.d2EmailChanged)
                    : null,
              ),
              if (ownPassword && changePassword != null)
                SettingsTile(
                  icon: LucideIcons.keyRound,
                  label: l.d2Password,
                  onTap: idle
                      ? () => _change(changePassword, l.d2PasswordChanged)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: _groupGap),
        ] else
          const SizedBox(height: _cardToSection),
        SectionLabel(l.d2Preferences),
        const SizedBox(height: _sectionToGroup),
        SettingsGroup(
          children: [
            SettingsTile(
              icon: LucideIcons.globe,
              label: l.d2Language,
              value: l.languageName,
              onTap: idle ? widget.onLanguage : null,
            ),
            SettingsTile(
              icon: LucideIcons.user,
              label: l.d2EditProfile,
              onTap: idle
                  ? () => _run(_Busy.editing, widget.onEditProfile)
                  : null,
            ),
            if (widget.onAvailability != null)
              SettingsTile(
                icon: LucideIcons.calendar,
                label: l.availTitle,
                onTap: idle ? widget.onAvailability : null,
              ),
            if (_student) _VisibleTile(onFailure: showFailure, enabled: idle),
          ],
        ),
        if (widget.onHelp case final help?) ...[
          const SizedBox(height: _cardToSection),
          SectionLabel(l.d2About),
          const SizedBox(height: _sectionToGroup),
          SettingsGroup(
            children: [
              SettingsTile(
                icon: LucideIcons.circleQuestionMark,
                label: l.d2Help,
                onTap: idle ? () => help(HelpTab.help) : null,
              ),
              SettingsTile(
                icon: LucideIcons.shieldCheck,
                label: l.d5Privacy,
                onTap: idle ? () => help(HelpTab.privacy) : null,
              ),
              SettingsTile(
                icon: LucideIcons.fileText,
                label: l.d5TermsTitle,
                onTap: idle ? () => help(HelpTab.terms) : null,
              ),
            ],
          ),
        ],
        const SizedBox(height: _groupGap),
        SettingsGroup(
          children: [
            SettingsTile(
              icon: LucideIcons.logOutDir,
              label: l.commonSignOut,
              chevron: false,
              busy: _busy == _Busy.signingOut,
              onTap: idle
                  ? () => _run(_Busy.signingOut, widget.onSignOut)
                  : null,
            ),
            SettingsTile(
              icon: LucideIcons.trash2,
              label: l.d2Delete,
              danger: true,
              busy: _busy == _Busy.deleting,
              onTap: idle ? _delete : null,
            ),
          ],
        ),
        const SizedBox(height: _groupToFooter),
        Text(
          l.d2Version(appVersion),
          style: type.footnote,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Initials, name and number, « Modifier ». Until the profile is there (not
/// set up, loading, offline) the account's e-mail stands in for the name.
class _AccountCard extends ConsumerWidget {
  const _AccountCard({
    required this.role,
    required this.editing,
    required this.onEdit,
  });

  final UserRole role;
  final bool editing;
  final VoidCallback? onEdit;

  /// The name and number are centred on the avatar and may reach
  /// [_textBleed] into the padding above and below it (mockup).
  static const _padding = EdgeInsetsDirectional.fromSTEB(15, 15, 15, 14.5);
  static const _textBleed = 4.0;
  static const _avatarGap = 13.0;
  static const _buttonGap = 12.0;
  static const _buttonWidth = 90.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final type = context.type;
    final user = ref.watch(authRepositoryProvider).currentUser;
    final email = user?.email ?? '';
    final student = role == UserRole.student;

    final AsyncValue<Object?> result;
    final String? name;
    final String? phone;
    if (student) {
      final r = ref.watch(myStudentProfileProvider);
      (result, name, phone) = (r, r.value?.fullName, r.value?.phone);
    } else {
      final r = ref.watch(myEmployerProfileProvider);
      (result, name, phone) = (r, r.value?.name, r.value?.phone);
    }
    final named = name != null && name.isNotEmpty;
    final String title;
    final String subtitle;
    if (named) {
      title = name;
      subtitle = phone == null || phone.isEmpty ? '' : Fmt.phoneIntl(phone);
    } else {
      title = email;
      subtitle = result.hasValue
          ? l.d2ProfileIncomplete
          : result.hasError
          ? l.d2ProfileUnavailable
          : l.commonLoading;
    }

    return AppCard(
      radius: Radii.box,
      padding: _padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: Sizes.avatar + 2 * _textBleed,
        ),
        child: Row(
          children: [
            InitialsTile(
              name: title,
              color: student ? avatarColor(c, user?.id ?? '') : c.greenSoft,
              border: student ? null : c.line,
              circle: student,
              size: Sizes.avatar,
              style: type.tileLabel,
            ),
            const SizedBox(width: _avatarGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: type.accountName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: textDirectionOf(title),
                    textAlign: startAlign(context),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: type.meta,
                      // A phone number reads left to right, also in Arabic.
                      textDirection: named ? TextDirection.ltr : null,
                    ),
                ],
              ),
            ),
            const SizedBox(width: _buttonGap),
            AppButton(
              label: l.d2Edit,
              variant: AppButtonVariant.outline,
              width: _buttonWidth,
              height: Sizes.roundButton,
              textStyle: type.buttonSmall,
              loading: editing,
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

/// C8: « Visible par les employeurs ». On, employers with an open post
/// nearby may find the student among « Candidats suggérés » and invite them.
class _VisibleTile extends ConsumerStatefulWidget {
  const _VisibleTile({required this.onFailure, required this.enabled});

  final ValueChanged<Object> onFailure;
  final bool enabled;

  @override
  ConsumerState<_VisibleTile> createState() => _VisibleTileState();
}

class _VisibleTileState extends ConsumerState<_VisibleTile> {
  var _saving = false;

  Future<void> _set(StudentProfile p, bool on) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(studentRepositoryProvider)
          .save(p.copyWith(visibleToEmployers: on));
      ref.invalidate(myStudentProfileProvider);
    } catch (e) {
      if (mounted) widget.onFailure(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final profile = ref.watch(myStudentProfileProvider).value;
    final on = profile?.visibleToEmployers ?? true;
    final canChange = widget.enabled && !_saving && profile != null;
    return SettingsTile(
      key: const ValueKey('d2-visible'),
      icon: LucideIcons.eye,
      label: l.d2Visible,
      detail: l.d2VisibleText,
      onTap: canChange ? () => _set(profile, !on) : null,
      trailing: Switch(
        key: const ValueKey('d2-visible-switch'),
        value: on,
        onChanged: canChange ? (v) => _set(profile, v) : null,
        thumbColor: WidgetStatePropertyAll(c.paper),
        trackColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? c.brandAccent : c.dotInactive,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }
}
