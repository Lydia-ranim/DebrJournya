import 'package:debrjournya/core/backend/clock.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/features/applications/data/application_repository.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/employer/data/employer_repository.dart';
import 'package:debrjournya/features/posts/data/post_repository.dart';
import 'package:debrjournya/features/student/student_draft.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  setUp(resetPrefs);

  test('after another sign-in, every list is the new account’s', () async {
    const password = 'motdepasse';
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      accounts: {'yasmine@example.com': password, 'cafe@example.com': password},
    );
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(testPrefs!),
        clockProvider.overrideWithValue(() => testNow),
        fakeBackendProvider.overrideWithValue(testBackend()),
        authRepositoryProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(container.dispose);
    Future<(int, int, bool, bool)> lists() async => (
      (await container.read(myApplicationsProvider.future)).apps.length,
      (await container.read(myPostsProvider.future)).length,
      await container.read(myStudentProfileProvider.future) != null,
      await container.read(myEmployerProfileProvider.future) != null,
    );

    await auth.signIn('yasmine@example.com', password);
    final student = await lists();
    expect(student.$1, greaterThan(0), reason: 'seed check');
    expect((student.$2, student.$3, student.$4), (0, true, false));

    await auth.signOut();
    await auth.signIn('cafe@example.com', password);
    await Future<void>.delayed(Duration.zero);
    final employer = await lists();
    expect(employer.$1, 0, reason: 'B10 still held Yasmine’s applications');
    expect(employer.$2, greaterThan(0));
    expect((employer.$3, employer.$4), (false, true));
  });
}
