import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/backend/fake_store.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/profile_repository.dart';
import 'package:debrjournya/features/employer/domain/employer_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// The app run without `env/dev.json` keeps accounts, the session, roles
/// and profiles on the phone, like Firebase Auth: each "launch" below builds new
/// fakes on the same preferences.
void main() {
  setUp(resetPrefs);

  FakeStore store(String name) => FakeStore(testPrefs!, name);

  test('the session and the accounts survive the app closing', () async {
    final first = FakeAuthRepository(
      delay: Duration.zero,
      store: store('auth'),
    );
    await first.signUp('amina@exemple.com', 'motdepasse');
    await pumpEventQueue();

    final second = FakeAuthRepository(
      delay: Duration.zero,
      store: store('auth'),
    );
    expect(second.currentUser?.email, 'amina@exemple.com');

    await second.signOut();
    await pumpEventQueue();
    final third = FakeAuthRepository(
      delay: Duration.zero,
      store: store('auth'),
    );
    expect(third.currentUser, isNull);
    // The account is still there: signing in works, signing up is refused.
    await third.signIn('amina@exemple.com', 'motdepasse');
    await expectLater(
      third.signUp('amina@exemple.com', 'motdepasse'),
      throwsA(isA<EmailTakenException>()),
    );
  });

  test('roles are kept per account across launches', () async {
    var me = 'a';
    final first = FakeProfileRepository(
      userId: () => me,
      store: store('roles'),
    );
    await first.setRole(UserRole.employer);
    await pumpEventQueue();

    final second = FakeProfileRepository(
      userId: () => me,
      store: store('roles'),
    );
    expect(await second.myRole(), UserRole.employer);
    me = 'b';
    expect(await second.myRole(), isNull);
  });

  test('a business profile survives; the sample data is still there', () async {
    const company = EmployerProfile(
      name: 'Café Amina',
      activity: 'food',
      communeId: 16001,
      address: '3 rue Didouche Mourad',
      phone: '+213661234567',
    );
    final first = testBackend()..remember(store('backend'));
    await first.saveEmployer('fake-amina@exemple.com', company);
    await pumpEventQueue();

    final second = testBackend()..remember(store('backend'));
    final saved = await second.employer('fake-amina@exemple.com');
    expect(saved?.name, 'Café Amina');
    expect(saved?.phone, '+213661234567');
    expect(await second.employer(FakeSeed.employer), isNotNull);
  });

  test('unreadable saved data is ignored', () async {
    await testPrefs!.setString('${FakeStore.prefix}auth', '{not json');
    final repo = FakeAuthRepository(delay: Duration.zero, store: store('auth'));
    expect(repo.currentUser, isNull);
  });
}
