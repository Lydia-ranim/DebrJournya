import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_checkbox.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/linked_text.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/password_field.dart';
import 'data/auth_repository.dart';
import 'logic/auth_cubits.dart';
import 'widgets/auth_form_view.dart';
import 'widgets/auth_layout.dart';
import 'widgets/social_buttons.dart';

/// Inscription: e-mail + password + consent → signed in at once (the
/// router moves on), or, if the server asks to confirm the address, a code
/// is e-mailed and [onCodeSent] opens the code screen. Google / Facebook
/// create the account directly (consent required too).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({
    super.key,
    this.onBack,
    this.onSignIn,
    this.onCodeSent,
    this.onOpenTerms,
    this.onOpenPrivacy,
  });

  final VoidCallback? onBack;
  final VoidCallback? onSignIn;
  final ValueChanged<String>? onCodeSent;
  final VoidCallback? onOpenTerms;
  final VoidCallback? onOpenPrivacy;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen>
    with OfflineBanner, AuthFormEffects {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _cubit = SignUpCubit(ref.read(authRepositoryProvider));

  @override
  void dispose() {
    _cubit.close();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _edited() => _cubit.fieldsChanged(_email.text, _password.text);

  void _submit() => _cubit.submit(_email.text, _password.text);

  // Signed in at once: the router moves on by itself (auth changes).
  @override
  void onCodeSent(String email) => widget.onCodeSent?.call(email);

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<SignUpCubit, AuthFormState>(
        bloc: _cubit,
        listener: authFormChanged,
        builder: _page,
      );

  Widget _page(BuildContext context, AuthFormState state) {
    final l = AppLocalizations.of(context);
    final notice = authProblemText(l, state.notice);
    return AuthLayout(
      title: l.signUpTitle,
      lead: AuthLead(l.signUpLead),
      onBack: widget.onBack,
      offline: offline,
      children: [
        AutofillGroup(
          child: Column(
            children: [
              AppTextField(
                label: l.authEmailLabel,
                controller: _email,
                hint: l.authEmailHint,
                forceLtr: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                error: authProblemText(l, state.emailError),
                onChanged: (_) => _edited(),
              ),
              const SizedBox(height: AuthGaps.field),
              PasswordField(
                label: l.authPasswordLabel,
                controller: _password,
                isNew: true,
                helper: l.authPasswordHelper,
                error: authProblemText(l, state.passwordError),
                textInputAction: TextInputAction.done,
                onChanged: (_) => _edited(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AuthGaps.field),
        AppCheckbox(
          value: state.accepted,
          onChanged: _cubit.accept,
          label: LinkedText(
            text: l.authConsent,
            links: {
              l.authTerms: () => widget.onOpenTerms?.call(),
              l.authPrivacy: () => widget.onOpenPrivacy?.call(),
            },
          ),
        ),
        const SizedBox(height: AuthGaps.beforeButton),
        if (notice != null) ...[
          NoticeBox(message: notice),
          const SizedBox(height: AuthGaps.between),
        ],
        AppButton(
          label: l.signUpButton,
          loading: state.busy,
          onPressed: state.ready ? _submit : null,
        ),
        SocialButtons(
          onPressed: _cubit.social,
          enabled: state.accepted && !state.busy,
        ),
        const SizedBox(height: AuthGaps.beforeButton),
        Center(
          child: LinkedText(
            text: l.signUpHaveAccount,
            links: {l.signUpSignInLink: () => widget.onSignIn?.call()},
          ),
        ),
      ],
    );
  }
}
