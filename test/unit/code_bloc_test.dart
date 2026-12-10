import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/domain/credentials.dart';
import 'package:debrjournya/features/auth/logic/code_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _email = 'lina@univ.dz';
final _right = FakeAuthRepository.code;
final _wrong = '9' * Credentials.codeLength;

CodeBloc _bloc(
  FakeAuthRepository auth, {
  Duration resendAfter = const Duration(seconds: 60),
}) {
  final bloc = CodeBloc(
    auth: auth,
    email: _email,
    purpose: CodePurpose.signUp,
    resendAfter: resendAfter,
  );
  addTearDown(bloc.close);
  return bloc;
}

FakeAuthRepository _auth({bool offline = false, bool expired = false}) =>
    FakeAuthRepository(
      delay: Duration.zero,
      offline: offline,
      expired: expired,
    );

Future<void> _type(CodeBloc bloc, String code) async {
  bloc
    ..add(CodeEdited(code))
    ..add(const CodeSubmitted());
  await pumpEventQueue();
}

void main() {
  test('the right code signs in', () async {
    final auth = _auth();
    final bloc = _bloc(auth);
    await _type(bloc, _right);
    expect(bloc.state.verified, isTrue);
    expect(bloc.state.busy, isFalse);
    expect(auth.currentUser?.email, _email);
  });

  test('an incomplete code is not sent', () async {
    final bloc = _bloc(_auth());
    await _type(bloc, '12');
    expect(bloc.state.verified, isFalse);
    expect(bloc.state.problem, isNull);
  });

  test('wrong codes count down the tries, then lock', () async {
    final bloc = _bloc(_auth());
    await _type(bloc, _wrong);
    expect(bloc.state.problem, CodeProblem.wrong);
    expect(bloc.state.triesLeft, 2);
    expect(bloc.state.code, isEmpty);

    bloc.add(const CodeEdited('1'));
    await pumpEventQueue();
    expect(bloc.state.problem, isNull, reason: 'typing again clears it');

    await _type(bloc, _wrong);
    await _type(bloc, _wrong);
    expect(bloc.state.problem, CodeProblem.noTriesLeft);
    expect(bloc.state.locked, isTrue);

    await _type(bloc, _right);
    expect(bloc.state.verified, isFalse, reason: 'locked until a resend');
  });

  test('an expired code locks too', () async {
    final bloc = _bloc(_auth(expired: true));
    await _type(bloc, _right);
    expect(bloc.state.problem, CodeProblem.expired);
    expect(bloc.state.locked, isTrue);
  });

  test('no network: counted for the banner, the code is kept', () async {
    final bloc = _bloc(_auth(offline: true));
    await _type(bloc, _right);
    expect(bloc.state.offline, 1);
    expect(bloc.state.problem, isNull);
    expect(bloc.state.code, _right);
  });

  test(
    'a resend after the countdown starts over: new tries, no lock',
    () async {
      final auth = _auth();
      final bloc = _bloc(auth, resendAfter: Duration.zero);
      for (var i = 0; i < CodeBloc.triesPerCode; i++) {
        await _type(bloc, _wrong);
      }
      expect(bloc.state.locked, isTrue);

      bloc.add(const CodeResendRequested());
      await pumpEventQueue();
      expect(auth.codesSent, [(_email, CodePurpose.signUp)]);
      expect(bloc.state.locked, isFalse);
      expect(bloc.state.problem, isNull);
      expect(bloc.state.triesLeft, CodeBloc.triesPerCode);
    },
  );

  test('the countdown: no resend before it ends, stops at zero', () async {
    final auth = _auth();
    final bloc = _bloc(auth, resendAfter: const Duration(seconds: 2));

    bloc.add(const CodeResendRequested());
    await pumpEventQueue();
    expect(auth.codesSent, isEmpty);
    expect(bloc.state.canResend, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 1300));
    expect(bloc.state.left, const Duration(seconds: 1));
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    expect(bloc.state.left, Duration.zero);
    expect(bloc.state.canResend, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(bloc.state.left, Duration.zero, reason: 'stops at zero');
  });
}
