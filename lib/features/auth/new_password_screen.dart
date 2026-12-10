import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/password_field.dart';
import 'data/auth_repository.dart';
import 'logic/auth_cubits.dart';
import 'widgets/auth_form_view.dart';
import 'widgets/auth_layout.dart';

/// Nouveau mot de passe: shown after a recovery code (the user is already
/// signed in by it). Saves the password, then [onDone].
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen>
    with OfflineBanner, AuthFormEffects {
  final _password = TextEditingController();
  late final _cubit = NewPasswordCubit(ref.read(authRepositoryProvider));

  @override
  void dispose() {
    _cubit.close();
    _password.dispose();
    super.dispose();
  }

  void _submit() => _cubit.submit(_password.text);

  @override
  void onDone() => widget.onDone?.call();

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<NewPasswordCubit, AuthFormState>(
        bloc: _cubit,
        listener: authFormChanged,
        builder: _page,
      );

  Widget _page(BuildContext context, AuthFormState state) {
    final l = AppLocalizations.of(context);
    final notice = authProblemText(l, state.notice);
    return AuthLayout(
      title: l.newPasswordTitle,
      lead: AuthLead(l.newPasswordLead),
      offline: offline,
      children: [
        PasswordField(
          label: l.authPasswordLabel,
          controller: _password,
          isNew: true,
          helper: l.authPasswordHelper,
          error: authProblemText(l, state.passwordError),
          textInputAction: TextInputAction.done,
          onChanged: (_) => _cubit.edited(),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AuthGaps.beforeButton),
        if (notice != null) ...[
          NoticeBox(message: notice),
          const SizedBox(height: AuthGaps.between),
        ],
        AppButton(
          label: l.newPasswordButton,
          loading: state.busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
