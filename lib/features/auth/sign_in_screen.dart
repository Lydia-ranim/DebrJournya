import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/linked_text.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/password_field.dart';
import '../../core/widgets/text_action.dart';
import 'data/auth_repository.dart';
import 'domain/credentials.dart';
import 'logic/auth_cubits.dart';
import 'widgets/auth_layout.dart';
import 'widgets/auth_form_view.dart';
import 'widgets/social_buttons.dart';

/// Connexion: e-mail + password, or Google / Facebook. A successful
/// sign-in is picked up by the router (auth changes), which opens A6 or the
/// user's home. An account whose e-mail was never confirmed gets a new code
/// and goes to the code screen through [onNeedsCode].
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({
    super.key,
    this.onCreateAccount,
    this.onForgotPassword,
    this.onNeedsCode,
  });

  final VoidCallback? onCreateAccount;
  final ValueChanged<String>? onForgotPassword;
  final ValueChanged<String>? onNeedsCode;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen>
    with OfflineBanner, AuthFormEffects {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _cubit = SignInCubit(ref.read(authRepositoryProvider));

  @override
  void dispose() {
    _cubit.close();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => _cubit.submit(_email.text, _password.text);

  @override
  void onCodeSent(String email) => widget.onNeedsCode?.call(email);

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<SignInCubit, AuthFormState>(
        bloc: _cubit,
        listener: authFormChanged,
        builder: _page,
      );

  Widget _page(BuildContext context, AuthFormState state) {
    final l = AppLocalizations.of(context);
    final notice = authProblemText(l, state.notice);
    return AuthLayout(
      title: l.signInTitle,
      lead: AuthLead(l.signInLead),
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
                onChanged: (_) => _cubit.edited(),
              ),
              const SizedBox(height: AuthGaps.field),
              PasswordField(
                label: l.authPasswordLabel,
                controller: _password,
                error: authProblemText(l, state.passwordError),
                textInputAction: TextInputAction.done,
                onChanged: (_) => _cubit.edited(),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextAction(
            label: l.signInForgot,
            onTap: () => widget.onForgotPassword?.call(
              Credentials.normalizeEmail(_email.text),
            ),
          ),
        ),
        if (notice != null) ...[
          NoticeBox(message: notice),
          const SizedBox(height: AuthGaps.between),
        ],
        const SizedBox(height: Space.xs),
        AppButton(
          label: l.signInButton,
          loading: state.busy,
          onPressed: _submit,
        ),
        SocialButtons(onPressed: _cubit.social, enabled: !state.busy),
        const SizedBox(height: AuthGaps.beforeButton),
        Center(
          child: LinkedText(
            text: l.signInNoAccount,
            links: {l.signInCreateLink: () => widget.onCreateAccount?.call()},
          ),
        ),
      ],
    );
  }
}
