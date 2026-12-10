import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';
import '../domain/credentials.dart';

sealed class CodeEvent {
  const CodeEvent();
}

/// The user typed in the boxes.
final class CodeEdited extends CodeEvent {
  const CodeEdited(this.code);
  final String code;
}

/// « Vérifier », or the last box filled.
final class CodeSubmitted extends CodeEvent {
  const CodeSubmitted();
}

/// « Renvoyer le code », once the countdown is over.
final class CodeResendRequested extends CodeEvent {
  const CodeResendRequested();
}

final class _Ticked extends CodeEvent {
  const _Ticked();
}

enum CodeProblem { wrong, noTriesLeft, expired, tooMany, failed }

const _keep = Object();

@immutable
class CodeState {
  const CodeState({
    required this.code,
    required this.left,
    this.wrongTries = 0,
    this.problem,
    this.busy = false,
    this.offline = 0,
    this.verified = false,
  });

  final String code;

  /// Time before the code can be sent again.
  final Duration left;
  final int wrongTries;
  final CodeProblem? problem;
  final bool busy;

  /// How many times the network was missing (the screen shows its banner
  /// each time this changes).
  final int offline;

  /// The code was right: the user is signed in.
  final bool verified;

  int get triesLeft => CodeBloc.triesPerCode - wrongTries;

  /// No more tries on this code: a new one must be sent.
  bool get locked =>
      problem == CodeProblem.noTriesLeft || problem == CodeProblem.expired;

  bool get canVerify =>
      code.length == Credentials.codeLength && !busy && !locked;

  bool get canResend => left <= Duration.zero && !busy;

  CodeState copyWith({
    String? code,
    Duration? left,
    int? wrongTries,
    Object? problem = _keep,
    bool? busy,
    int? offline,
    bool? verified,
  }) => CodeState(
    code: code ?? this.code,
    left: left ?? this.left,
    wrongTries: wrongTries ?? this.wrongTries,
    problem: problem == _keep ? this.problem : problem as CodeProblem?,
    busy: busy ?? this.busy,
    offline: offline ?? this.offline,
    verified: verified ?? this.verified,
  );
}

/// A5 · Code: checks the e-mailed code ([purpose]) for [email]. 3 tries per
/// code, then locked until a new one is sent; resend after [resendAfter].
class CodeBloc extends Bloc<CodeEvent, CodeState> {
  CodeBloc({
    required this.auth,
    required this.email,
    required this.purpose,
    this.resendAfter = const Duration(seconds: 60),
    String initialCode = '',
  }) : super(CodeState(code: initialCode, left: resendAfter)) {
    on<CodeEdited>(_edited);
    on<CodeSubmitted>(_verify);
    on<CodeResendRequested>(_resend);
    on<_Ticked>(_tick);
    _startCountdown();
  }

  static const triesPerCode = 3;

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

  void _tick(_Ticked event, Emitter<CodeState> emit) {
    var left = state.left - const Duration(seconds: 1);
    if (left <= Duration.zero) {
      left = Duration.zero;
      _ticker?.cancel();
    }
    emit(state.copyWith(left: left));
  }

  void _edited(CodeEdited event, Emitter<CodeState> emit) {
    emit(
      state.copyWith(
        code: event.code,
        problem: state.problem == CodeProblem.wrong ? null : state.problem,
      ),
    );
  }

  Future<void> _verify(CodeSubmitted event, Emitter<CodeState> emit) async {
    if (!state.canVerify) return;
    emit(state.copyWith(busy: true));
    try {
      await auth.verifyCode(email, state.code, purpose);
      emit(state.copyWith(busy: false, verified: true));
    } on InvalidCodeException {
      final tries = state.wrongTries + 1;
      emit(
        state.copyWith(
          busy: false,
          wrongTries: tries,
          code: '',
          problem: tries >= triesPerCode
              ? CodeProblem.noTriesLeft
              : CodeProblem.wrong,
        ),
      );
    } on CodeExpiredException {
      emit(state.copyWith(busy: false, problem: CodeProblem.expired));
    } catch (e) {
      emit(_failed(e));
    }
  }

  Future<void> _resend(
    CodeResendRequested event,
    Emitter<CodeState> emit,
  ) async {
    if (!state.canResend) return;
    emit(state.copyWith(busy: true));
    try {
      await auth.sendCode(email, purpose);
      emit(
        state.copyWith(
          busy: false,
          wrongTries: 0,
          problem: null,
          code: '',
          left: resendAfter,
        ),
      );
      _startCountdown();
    } catch (e) {
      emit(_failed(e));
    }
  }

  CodeState _failed(Object e) => switch (e) {
    NoConnectionException() => state.copyWith(
      busy: false,
      offline: state.offline + 1,
    ),
    TooManyRequestsException() => state.copyWith(
      busy: false,
      problem: CodeProblem.tooMany,
    ),
    _ => _unexpected(e),
  };

  CodeState _unexpected(Object e) {
    debugPrint('auth failed: $e');
    return state.copyWith(busy: false, problem: CodeProblem.failed);
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}
