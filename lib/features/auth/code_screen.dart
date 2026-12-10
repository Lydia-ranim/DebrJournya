import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/code_input.dart';
import '../../core/widgets/linked_text.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../core/widgets/text_action.dart';
import 'data/auth_repository.dart';
import 'domain/credentials.dart';
import 'logic/code_bloc.dart';

/// A5 · Code: the code e-mailed to [email], to confirm a new
/// account or to reset a password ([purpose]). Verifies through
/// [authRepositoryProvider] (which signs the user in) in [CodeBloc]; 3 tries
/// per code, resend after 60 s.
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({
    super.key,
    required this.email,
    this.purpose = CodePurpose.signUp,
    this.onVerified,
    this.onChangeEmail,
    this.initialCode = '',
    this.resendAfter = const Duration(seconds: 60),
    this.previewCode,
  });

  final String email;
  final CodePurpose purpose;
  final VoidCallback? onVerified;

  /// Back to the e-mail form (also the back button).
  final VoidCallback? onChangeEmail;

  /// Pre-filled digits (used by golden tests).
  final String initialCode;
  final Duration resendAfter;

  /// The code that works when the app runs without a server (fake data, no
  /// e-mail is sent): shown so the preview can go on. Null with Supabase.
  final String? previewCode;

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  // Measured on the mockups (pt).
  static const _backPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 0, 0);
  static const _bannerPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0);
  static const _backToTitle = 16.0;
  static const _titleToLead = 9.0;
  static const _leadToCode = 32.5;
  static const _codeToTimer = 19.0;
  static const _timerToNotice = 19.0;
  static const _timerIcon = 18.0;
  static const _timerGap = 9.0;
  static const _buttonPadding = EdgeInsetsDirectional.fromSTEB(20, 12, 20, 40);
  static const _codeLength = Credentials.codeLength;
  static const _offlineFor = Duration(seconds: 4);

  late final _code = TextEditingController(text: widget.initialCode);
  late final _bloc = CodeBloc(
    auth: ref.read(authRepositoryProvider),
    email: widget.email,
    purpose: widget.purpose,
    resendAfter: widget.resendAfter,
    initialCode: widget.initialCode,
  );
  late CodeState _seen = _bloc.state;
  Timer? _offlineTimer;
  bool _offline = false;

  @override
  void dispose() {
    _offlineTimer?.cancel();
    _bloc.close();
    _code.dispose();
    super.dispose();
  }

  void _showOffline() {
    _offlineTimer?.cancel();
    _offlineTimer = Timer(_offlineFor, () {
      if (mounted) setState(() => _offline = false);
    });
    setState(() => _offline = true);
  }

  // Reads the boxes, not the bloc: the last digit may not have reached it.
  void _verify() {
    final s = _bloc.state;
    if (_code.text.length != _codeLength || s.busy || s.locked) return;
    FocusScope.of(context).unfocus();
    _bloc.add(const CodeSubmitted());
  }

  void _changed(BuildContext context, CodeState now) {
    final before = _seen;
    _seen = now;
    if (now.code.isEmpty && _code.text.isNotEmpty) _code.clear();
    if (now.offline != before.offline) _showOffline();
    if (now.verified && !before.verified) widget.onVerified?.call();
  }

  String _message(AppLocalizations l, CodeState s) => switch (s.problem!) {
    CodeProblem.wrong => l.codeWrong(s.triesLeft),
    CodeProblem.noTriesLeft => l.codeNoTriesLeft,
    CodeProblem.expired => l.codeExpired,
    CodeProblem.tooMany => l.commonTooManyRequests,
    CodeProblem.failed => l.commonUnexpectedError,
  };

  @override
  Widget build(BuildContext context) => BlocConsumer<CodeBloc, CodeState>(
    bloc: _bloc,
    listener: _changed,
    builder: _page,
  );

  Widget _page(BuildContext context, CodeState state) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final c = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // The address stays left to right inside Arabic text.
    final shown = '\u2066${widget.email}\u2069';
    final m = state.left.inSeconds ~/ 60;
    final s = (state.left.inSeconds % 60).toString().padLeft(2, '0');
    final time = '$m:$s';

    final timer = state.left > Duration.zero
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.clock, size: _timerIcon, color: c.textSecondary),
              const SizedBox(width: _timerGap),
              Flexible(
                child: LinkedText(
                  text: l.codeResendIn(time),
                  links: const {},
                  emphasis: {time},
                  style: type.control.copyWith(
                    color: c.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          )
        : Center(
            child: TextAction(
              label: l.codeResend,
              onTap: state.canResend
                  ? () => _bloc.add(const CodeResendRequested())
                  : null,
            ),
          );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: _backPadding,
          child: RoundIconButton(
            icon: LucideIcons.chevronLeftDir,
            tooltip: l.commonBack,
            onPressed: widget.onChangeEmail,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: _backToTitle),
              Semantics(
                header: true,
                child: Text(switch (widget.purpose) {
                  CodePurpose.signUp => l.codeTitleSignUp,
                  CodePurpose.recovery => l.codeTitle,
                  CodePurpose.emailChange => l.codeTitleEmailChange,
                }, style: type.display),
              ),
              const SizedBox(height: _titleToLead),
              LinkedText(
                text: '${l.codeSentToEmail(shown)} ${l.codeChangeEmail}',
                emphasis: {shown},
                links: {l.codeChangeEmail: () => widget.onChangeEmail?.call()},
                style: type.body,
              ),
              const SizedBox(height: _leadToCode),
              CodeInput(
                controller: _code,
                length: _codeLength,
                autofocus: widget.initialCode.isEmpty,
                enabled: !state.locked,
                error: state.problem == CodeProblem.wrong,
                semanticsLabel: l.codeFieldLabel(_codeLength),
                onChanged: (code) => _bloc.add(CodeEdited(code)),
                onCompleted: (_) => _verify(),
              ),
              const SizedBox(height: _codeToTimer),
              timer,
              // The reset e-mail still holds a link, not a code.
              if (widget.purpose == CodePurpose.recovery) ...[
                const SizedBox(height: Space.md),
                Center(
                  child: Text(
                    l.codeLinkHint,
                    textAlign: TextAlign.center,
                    style: type.caption,
                  ),
                ),
              ],
              if (widget.previewCode case final code?) ...[
                const SizedBox(height: Space.md),
                Center(
                  child: Text(
                    l.codePreviewHint(code),
                    textAlign: TextAlign.center,
                    style: type.caption,
                  ),
                ),
              ],
              if (state.problem != null) ...[
                const SizedBox(height: _timerToNotice),
                NoticeBox(message: _message(l, state)),
              ],
              const SizedBox(height: Space.xxl),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: SingleChildScrollView(child: body)),
                Padding(
                  padding: _buttonPadding,
                  child: AppButton(
                    label: l.codeVerify,
                    loading: state.busy,
                    onPressed: state.canVerify ? _verify : null,
                  ),
                ),
              ],
            ),
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              child: Padding(
                padding: _bannerPadding,
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: _offline
                      ? StatusBanner(
                          icon: LucideIcons.wifiOff,
                          message: l.commonNoConnection,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
