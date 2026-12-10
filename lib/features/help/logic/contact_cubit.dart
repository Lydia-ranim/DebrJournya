import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/backend/errors.dart';
import '../data/support_repository.dart';

enum ContactProblem { tooShort, tooMany, unexpected }

class ContactState {
  const ContactState({
    this.subject = SupportSubject.application,
    this.problem,
    this.busy = false,
    this.offline = 0,
    this.sent = 0,
  });

  final SupportSubject subject;
  final ContactProblem? problem;
  final bool busy;

  /// Bumped at each failure for lack of network (the screen shows a banner).
  final int offline;

  /// Bumped at each message sent (the screen clears the box, says so).
  final int sent;

  ContactState copyWith({
    SupportSubject? subject,
    ContactProblem? problem,
    bool clearProblem = false,
    bool? busy,
    int? offline,
    int? sent,
  }) => ContactState(
    subject: subject ?? this.subject,
    problem: clearProblem ? null : problem ?? this.problem,
    busy: busy ?? this.busy,
    offline: offline ?? this.offline,
    sent: sent ?? this.sent,
  );
}

/// D5 « Nous écrire »: a subject, a message of 10 characters or more.
class ContactCubit extends Cubit<ContactState> {
  ContactCubit(this._support) : super(const ContactState());

  final SupportRepository _support;

  static const minLength = 10;
  static const maxLength = 2000;

  void pick(SupportSubject subject) =>
      emit(state.copyWith(subject: subject, clearProblem: true));

  void edited() {
    if (state.problem != null) emit(state.copyWith(clearProblem: true));
  }

  Future<void> send(String message) async {
    if (state.busy) return;
    if (message.trim().length < minLength) {
      emit(state.copyWith(problem: ContactProblem.tooShort));
      return;
    }
    emit(state.copyWith(busy: true, clearProblem: true));
    try {
      await _support.send(state.subject, message);
      _put(state.copyWith(busy: false, sent: state.sent + 1));
    } on NoConnectionException {
      _put(state.copyWith(busy: false, offline: state.offline + 1));
    } on TooManyMessagesException {
      _put(state.copyWith(busy: false, problem: ContactProblem.tooMany));
    } on Object {
      _put(state.copyWith(busy: false, problem: ContactProblem.unexpected));
    }
  }

  void _put(ContactState s) {
    if (!isClosed) emit(s);
  }
}
