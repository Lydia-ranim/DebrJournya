import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/features/student/student_draft.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Seen on a phone: the app closed during the profile setup (B1) and
/// everything typed was gone when it opened again.
void main() {
  setUp(resetPrefs);

  /// One run of the app: a fresh container on the same phone storage.
  ProviderContainer run() {
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(testPrefs!)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('a setup draft survives the app closing', () {
    final first = run();
    first.read(studentDraftProvider.notifier)
      ..start(null)
      ..update((p) => p.copyWith(fullName: 'Lina Benali', communeId: 558));
    first.dispose();

    final next = run();
    next.read(studentDraftProvider.notifier).start(null);
    final draft = next.read(studentDraftProvider);
    expect(draft.fullName, 'Lina Benali');
    expect(draft.communeId, 558);
  });

  test('editing a finished profile starts from that profile', () {
    final first = run();
    first.read(studentDraftProvider.notifier)
      ..start(null)
      ..update((p) => p.copyWith(fullName: 'Brouillon'));
    first.dispose();

    final next = run();
    final saved = StudentDraft.empty.copyWith(
      fullName: 'Lina Benali',
      onboarded: true,
    );
    next.read(studentDraftProvider.notifier).start(saved);
    expect(next.read(studentDraftProvider).fullName, 'Lina Benali');
  });

  test('the draft belongs to the account: sign-out forgets it', () {
    expect(PrefKeys.account, contains(PrefKeys.studentDraft));
  });
}
