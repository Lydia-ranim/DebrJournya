import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';

sealed class EmailLinkEvent {
  const EmailLinkEvent();
}

/// « J'ai confirmé mon adresse » ([quiet]: the app came back to the
/// foreground, so no notice if the link isn't opened yet).
final class LinkCheckRequested extends EmailLinkEvent {
  const LinkCheckRequested({this.quiet = false});
  final bool quiet;
}

/// « Renvoyer l'e-mail », once the countdown is over.
final class LinkResendRequested extends EmailLinkEvent {
  const LinkResendRequested();
}

final class _Ticked extends EmailLinkEvent {
  const _Ticked();
}

enum LinkProblemNotice { notYet, tooMany, failed }

const _keep = Object();

@immutable
class EmailLinkState {
  const EmailLinkState({
    required this.left,
    this.problem,
    this.busy = false,
    this.offline = 0,
    this.confirmed = false,
  });

  /// Time before the e-mail can be sent again.
  final Duration left;
  final LinkProblemNotice? problem;
  final bool busy;

  /// How many times the network was missing (the screen shows its banner
  /// each time this changes).
  final int offline;

  /// The link was opened: the user is signed in.
  final bool confirmed;

  bool get canResend => left <= Duration.zero && !busy;

  EmailLinkState copyWith({
    Duration? left,
    Object? problem = _keep,
    bool? busy,
    int? offline,
    bool? confirmed,
  }) => EmailLinkState(
    left: left ?? this.left,
    problem: problem == _keep ? this.problem : problem as LinkProblemNotice?,
    busy: busy ?? this.busy,
    offline: offline ?? this.offline,
    confirmed: confirmed ?? this.confirmed,
  );
}

/// A5: a link was e-mailed to [email] ([purpose]). After sign-up, checks
/// that it was opened (« J'ai confirmé », or the app coming back); for every
/// purpose, sends it again after [resendAfter].
class EmailLinkBloc extends Bloc<EmailLinkEvent, EmailLinkState> {
  EmailLinkBloc({
    required this.auth,
    required this.email,
    required this.purpose,
    this.resendAfter = const Duration(seconds: 60),
  }) : super(EmailLinkState(left: resendAfter)) {
    on<LinkCheckRequested>(_check);
    on<LinkResendRequested>(_resend);
    on<_Ticked>(_tick);
    _startCountdown();
  }

  final AuthRepository auth;
  final String email;
  final CodePurpose purpose;
  final Duration resendAfter;
  Timer? _ticker;

  void _startCountdown() {
    _ticker?.cancel();
    if (resendAfter <= Duration.zero) return;
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => add(const _Ticked()),
    );
  }

  void _tick(_Ticked event, Emitter<EmailLinkState> emit) {
    var left = state.left - const Duration(seconds: 1);
    if (left <= Duration.zero) {
      left = Duration.zero;
      _ticker?.cancel();
    }
    emit(state.copyWith(left: left));
  }

  Future<void> _check(
    LinkCheckRequested event,
    Emitter<EmailLinkState> emit,
  ) async {
    if (purpose != CodePurpose.signUp || state.busy || state.confirmed) return;
    emit(state.copyWith(busy: !event.quiet));
    try {
      await auth.checkConfirmed(email);
      emit(state.copyWith(busy: false, problem: null, confirmed: true));
    } on NotConfirmedYetException {
      emit(
        state.copyWith(
          busy: false,
          problem: event.quiet ? state.problem : LinkProblemNotice.notYet,
        ),
      );
    } catch (e) {
      emit(event.quiet ? state.copyWith(busy: false) : _failed(e));
    }
  }

  Future<void> _resend(
    LinkResendRequested event,
    Emitter<EmailLinkState> emit,
  ) async {
    if (!state.canResend) return;
    emit(state.copyWith(busy: true));
    try {
      await auth.sendCode(email, purpose);
      emit(state.copyWith(busy: false, problem: null, left: resendAfter));
      _startCountdown();
    } catch (e) {
      emit(_failed(e));
    }
  }

  EmailLinkState _failed(Object e) => switch (e) {
    NoConnectionException() => state.copyWith(
      busy: false,
      offline: state.offline + 1,
    ),
    TooManyRequestsException() => state.copyWith(
      busy: false,
      problem: LinkProblemNotice.tooMany,
    ),
    _ => _unexpected(e),
  };

  EmailLinkState _unexpected(Object e) {
    debugPrint('auth failed: $e');
    return state.copyWith(busy: false, problem: LinkProblemNotice.failed);
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}
