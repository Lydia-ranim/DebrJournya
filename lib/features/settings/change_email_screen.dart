import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/bottom_action_bar.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/page_notice.dart';
import '../../core/widgets/password_field.dart';
import '../../core/widgets/top_bar.dart';
import '../auth/data/auth_repository.dart';
import '../auth/logic/auth_cubits.dart';
import '../auth/widgets/auth_form_view.dart';
import '../auth/widgets/auth_layout.dart';

/// Réglages · « Changer d’e-mail »: the new address and the current
/// password. The address changes at once ([onDone]), or a link goes to the
/// new address and [onCodeSent] opens A5 (true once closed with « Terminé »):
/// the address changes later, when the link is opened, so this closes
/// without « E-mail modifié ».
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({
    super.key,
    required this.onBack,
    required this.onCodeSent,
    required this.onDone,
  });

  final VoidCallback onBack;
  final Future<bool> Function(String email) onCodeSent;
  final VoidCallback onDone;

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen>
    with PageNotices, AuthFormEffects {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _cubit = ChangeEmailCubit(ref.read(authRepositoryProvider));

  @override
  void dispose() {
    _cubit.close();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => _cubit.submit(_email.text, _password.text);

  @override
  void showOffline() =>
      showNotice(PageNotice.offline(AppLocalizations.of(context)));

  @override
  Future<void> onCodeSent(String email) async {
    if (await widget.onCodeSent(email) && mounted) widget.onBack();
  }

  @override
  void onDone() => widget.onDone();

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ChangeEmailCubit, AuthFormState>(
        bloc: _cubit,
        listener: authFormChanged,
        builder: _page,
      );

  Widget _page(BuildContext context, AuthFormState state) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final current = ref.read(authRepositoryProvider).currentUser?.email ?? '';
    final problem = authProblemText(l, state.notice);
    return FormPage(
      notice: notice,
      topGap: Space.xl,
      header: TopBar(title: l.emailChangeTitle, onBack: widget.onBack),
      bottom: BottomActionBar(
        child: AppButton(
          label: l.commonContinue,
          loading: state.busy,
          onPressed: _submit,
        ),
      ),
      children: [
        Text(l.emailChangeLead, style: type.formLead),
        const SizedBox(height: Space.md),
        // The address stays left to right inside Arabic text.
        Text(l.emailChangeCurrent('\u2066$current\u2069'), style: type.meta),
        const SizedBox(height: Space.xl),
        AppTextField(
          label: l.emailChangeNewLabel,
          controller: _email,
          hint: l.authEmailHint,
          forceLtr: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          error: authProblemText(l, state.emailError),
          onChanged: (_) => _cubit.edited(),
        ),
        const SizedBox(height: AuthGaps.field),
        PasswordField(
          label: l.authCurrentPasswordLabel,
          controller: _password,
          error: authProblemText(l, state.passwordError),
          textInputAction: TextInputAction.done,
          onChanged: (_) => _cubit.edited(),
          onSubmitted: (_) => _submit(),
        ),
        if (problem != null) ...[
          const SizedBox(height: AuthGaps.beforeButton),
          NoticeBox(message: problem),
        ],
      ],
    );
  }
}
