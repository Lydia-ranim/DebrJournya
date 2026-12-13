import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/linked_text.dart';
import '../../core/widgets/notice_box.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../core/widgets/text_action.dart';
import 'data/auth_repository.dart';
import 'logic/email_link_bloc.dart';

/// A5 · « Vérifie ta boîte mail »: a link was e-mailed to [email] (Firebase
/// sends links, not codes; designed by Claude in the A5 style, 2026-12-13).
/// After sign-up ([CodePurpose.signUp]) « J'ai confirmé mon adresse » (and
/// the app coming back to the foreground) checks that it was opened, then
/// [onDone]. After « Mot de passe oublié » or « Changer d'e-mail » the main
/// button only closes ([onDone]). The e-mail can be sent again after
/// [resendAfter].
class EmailLinkScreen extends ConsumerStatefulWidget {
  const EmailLinkScreen({
    super.key,
    required this.email,
    this.purpose = CodePurpose.signUp,
    this.onDone,
    this.onChangeEmail,
    this.resendAfter = const Duration(seconds: 60),
    this.preview = false,
  });

  final String email;
  final CodePurpose purpose;
  final VoidCallback? onDone;

  /// Back to the e-mail form (also the back button).
  final VoidCallback? onChangeEmail;
  final Duration resendAfter;

  /// The app runs without a server (fake data, no e-mail is sent): says so.
  final bool preview;

  @override
  ConsumerState<EmailLinkScreen> createState() => _EmailLinkScreenState();
}

class _EmailLinkScreenState extends ConsumerState<EmailLinkScreen> {
  // Measured on the A5 mockup (pt), as the former code screen.
  static const _backPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 0, 0);
  static const _bannerPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0);
  static const _backToTile = 16.0;
  static const _tileToTitle = 20.0;
  static const _titleToLead = 9.0;
  static const _leadToHint = 12.0;
  static const _hintToTimer = 32.5;
  static const _timerToNotice = 19.0;
  static const _timerIcon = 18.0;
  static const _timerGap = 9.0;
  static const _buttonPadding = EdgeInsetsDirectional.fromSTEB(20, 12, 20, 40);
  static const _offlineFor = Duration(seconds: 4);

  late final _bloc = EmailLinkBloc(
    auth: ref.read(authRepositoryProvider),
    email: widget.email,
    purpose: widget.purpose,
    resendAfter: widget.resendAfter,
  );
  late EmailLinkState _seen = _bloc.state;
  AppLifecycleListener? _lifecycle;
  Timer? _offlineTimer;
  bool _offline = false;

  bool get _signUp => widget.purpose == CodePurpose.signUp;

  @override
  void initState() {
    super.initState();
    if (_signUp) {
      // Back from the mail app: the link may have been opened.
      _lifecycle = AppLifecycleListener(
        onResume: () => _bloc.add(const LinkCheckRequested(quiet: true)),
      );
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _offlineTimer?.cancel();
    _bloc.close();
    super.dispose();
  }

  void _showOffline() {
    _offlineTimer?.cancel();
    _offlineTimer = Timer(_offlineFor, () {
      if (mounted) setState(() => _offline = false);
    });
    setState(() => _offline = true);
  }

  void _changed(BuildContext context, EmailLinkState now) {
    final before = _seen;
    _seen = now;
    if (now.offline != before.offline) _showOffline();
    if (now.confirmed && !before.confirmed) widget.onDone?.call();
  }

  String _message(AppLocalizations l, LinkProblemNotice p) => switch (p) {
    LinkProblemNotice.notYet => l.linkNotYet,
    LinkProblemNotice.tooMany => l.commonTooManyRequests,
    LinkProblemNotice.failed => l.commonUnexpectedError,
  };

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<EmailLinkBloc, EmailLinkState>(
        bloc: _bloc,
        listener: _changed,
        builder: _page,
      );

  Widget _page(BuildContext context, EmailLinkState state) {
    final l = AppLocalizations.of(context);
    final type = context.type;
    final c = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // The address stays left to right inside Arabic text.
    final shown = '\u2066${widget.email}\u2069';
    final m = state.left.inSeconds ~/ 60;
    final s = (state.left.inSeconds % 60).toString().padLeft(2, '0');
    final time = '$m:$s';

    final (title, lead, button) = switch (widget.purpose) {
      CodePurpose.signUp => (
        l.linkTitleSignUp,
        l.linkLeadSignUp(shown),
        l.linkConfirmed,
      ),
      CodePurpose.recovery => (
        l.linkTitleRecovery,
        l.linkLeadRecovery(shown),
        l.linkBackToSignIn,
      ),
      CodePurpose.emailChange => (
        l.linkTitleEmailChange,
        l.linkLeadEmailChange(shown),
        l.linkDone,
      ),
    };

    final timer = state.left > Duration.zero
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.clock, size: _timerIcon, color: c.textSecondary),
              const SizedBox(width: _timerGap),
              Flexible(
                child: LinkedText(
                  text: l.linkResendIn(time),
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
              label: l.linkResend,
              onTap: state.canResend
                  ? () => _bloc.add(const LinkResendRequested())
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
              const SizedBox(height: _backToTile),
              ExcludeSemantics(
                child: IconTile(
                  color: c.blueTile,
                  child: Icon(
                    LucideIcons.mailCheck,
                    size: Sizes.icon,
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: _tileToTitle),
              Semantics(header: true, child: Text(title, style: type.display)),
              const SizedBox(height: _titleToLead),
              LinkedText(
                text: _signUp ? '$lead ${l.linkChangeEmail}' : lead,
                emphasis: {shown},
                links: _signUp
                    ? {l.linkChangeEmail: () => widget.onChangeEmail?.call()}
                    : const {},
                style: type.body,
              ),
              const SizedBox(height: _leadToHint),
              Text(l.linkSpamHint, style: type.caption),
              if (widget.preview && _signUp) ...[
                const SizedBox(height: Space.sm),
                Text(l.linkPreviewHint, style: type.caption),
              ],
              const SizedBox(height: _hintToTimer),
              timer,
              if (state.problem case final p?) ...[
                const SizedBox(height: _timerToNotice),
                NoticeBox(message: _message(l, p)),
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
                    label: button,
                    loading: state.busy,
                    onPressed: state.busy
                        ? null
                        : _signUp
                        ? () => _bloc.add(const LinkCheckRequested())
                        : widget.onDone,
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
