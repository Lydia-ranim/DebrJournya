import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/notice_box.dart';
import 'data/auth_repository.dart';
import 'logic/auth_cubits.dart';
import 'widgets/auth_form_view.dart';
import 'widgets/auth_layout.dart';

/// Mot de passe oublié: e-mails a reset link (the new password is chosen
/// on the page it opens), then [onCodeSent] opens A5 « Lien envoyé ».
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
    this.onBack,
    this.onCodeSent,
  });

  final String initialEmail;
  final VoidCallback? onBack;
  final ValueChanged<String>? onCodeSent;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with OfflineBanner, AuthFormEffects {
  late final _email = TextEditingController(text: widget.initialEmail);
  late final _cubit = ForgotPasswordCubit(ref.read(authRepositoryProvider));

  @override
  void dispose() {
    _cubit.close();
    _email.dispose();
    super.dispose();
  }

  void _submit() => _cubit.submit(_email.text);

  @override
  void onCodeSent(String email) => widget.onCodeSent?.call(email);

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ForgotPasswordCubit, AuthFormState>(
        bloc: _cubit,
        listener: authFormChanged,
        builder: _page,
      );

  Widget _page(BuildContext context, AuthFormState state) {
    final l = AppLocalizations.of(context);
    final notice = authProblemText(l, state.notice);
    return AuthLayout(
      title: l.forgotTitle,
      lead: AuthLead(l.forgotLead),
      onBack: widget.onBack,
      offline: offline,
      children: [
        AppTextField(
          label: l.authEmailLabel,
          controller: _email,
          hint: l.authEmailHint,
          forceLtr: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          error: authProblemText(l, state.emailError),
          onChanged: (_) => _cubit.edited(),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AuthGaps.beforeButton),
        if (notice != null) ...[
          NoticeBox(message: notice),
          const SizedBox(height: AuthGaps.between),
        ],
        AppButton(
          label: l.forgotButton,
          loading: state.busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
