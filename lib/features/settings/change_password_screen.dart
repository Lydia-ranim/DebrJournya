import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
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

/// Réglages · « Changer le mot de passe »: the current one, then the new
/// one; [onDone] once saved.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({
    super.key,
    required this.onBack,
    required this.onDone,
  });

  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen>
    with PageNotices, AuthFormEffects {
  final _current = TextEditingController();
  final _next = TextEditingController();
  late final _cubit = ChangePasswordCubit(ref.read(authRepositoryProvider));

  @override
  void dispose() {
    _cubit.close();
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  void _submit() => _cubit.submit(_current.text, _next.text);

  @override
  void showOffline() =>
      showNotice(PageNotice.offline(AppLocalizations.of(context)));

  @override
  void onDone() => widget.onDone();

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ChangePasswordCubit, AuthFormState>(
        bloc: _cubit,
        listener: authFormChanged,
        builder: _page,
      );

  Widget _page(BuildContext context, AuthFormState state) {
    final l = AppLocalizations.of(context);
    final problem = authProblemText(l, state.notice);
    return FormPage(
      notice: notice,
      topGap: Space.xl,
      header: TopBar(title: l.passwordChangeTitle, onBack: widget.onBack),
      bottom: BottomActionBar(
        child: AppButton(
          label: l.commonSave,
          loading: state.busy,
          onPressed: _submit,
        ),
      ),
      children: [
        Text(l.passwordChangeLead, style: context.type.formLead),
        const SizedBox(height: Space.xl),
        AutofillGroup(
          child: Column(
            children: [
              PasswordField(
                label: l.authCurrentPasswordLabel,
                controller: _current,
                error: authProblemText(l, state.passwordError),
                textInputAction: TextInputAction.next,
                onChanged: (_) => _cubit.edited(),
              ),
              const SizedBox(height: AuthGaps.field),
              PasswordField(
                label: l.passwordChangeNewLabel,
                controller: _next,
                isNew: true,
                helper: l.authPasswordHelper,
                error: authProblemText(l, state.newPasswordError),
                textInputAction: TextInputAction.done,
                onChanged: (_) => _cubit.edited(),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        if (problem != null) ...[
          const SizedBox(height: AuthGaps.beforeButton),
          NoticeBox(message: problem),
        ],
      ],
    );
  }
}
