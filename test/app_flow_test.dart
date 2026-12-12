// The real app (router, storage, locale) driven end to end, on the fake
// auth and profile repositories.
import 'dart:async';
import 'dart:typed_data';

import 'package:debrjournya/app.dart';
import 'package:debrjournya/core/backend/clock.dart';
import 'package:debrjournya/core/backend/fake_backend.dart';
import 'package:debrjournya/core/backend/fake_store.dart';
import 'package:debrjournya/core/geo/geo.dart';
import 'package:debrjournya/core/l10n/app_localizations.dart';
import 'package:debrjournya/core/matching/schedule.dart';
import 'package:debrjournya/core/router/app_router.dart';
import 'package:debrjournya/core/storage/cache.dart';
import 'package:debrjournya/core/storage/preferences.dart';
import 'package:debrjournya/core/widgets/app_button.dart';
import 'package:debrjournya/core/widgets/initials_tile.dart';
import 'package:debrjournya/core/widgets/password_field.dart';
import 'package:debrjournya/core/widgets/underline_tabs.dart';
import 'package:debrjournya/features/applications/domain/application.dart';
import 'package:debrjournya/features/applications/contact_screen.dart';
import 'package:debrjournya/features/applications/employer/applicant_screen.dart';
import 'package:debrjournya/features/applications/employer/applicants_screen.dart';
import 'package:debrjournya/features/applications/student/applied_screen.dart';
import 'package:debrjournya/features/applications/student/apply_screen.dart';
import 'package:debrjournya/features/applications/student/my_applications_screen.dart';
import 'package:debrjournya/features/auth/code_screen.dart';
import 'package:debrjournya/features/auth/data/auth_repository.dart';
import 'package:debrjournya/features/auth/data/profile_repository.dart';
import 'package:debrjournya/features/auth/new_password_screen.dart';
import 'package:debrjournya/features/auth/sign_in_screen.dart';
import 'package:debrjournya/features/auth/sign_up_screen.dart';
import 'package:debrjournya/features/cv/cv_edit_screen.dart';
import 'package:debrjournya/features/cv/cv_export_screen.dart';
import 'package:debrjournya/features/cv/cv_screen.dart';
import 'package:debrjournya/features/cv/data/cv_pdf_maker.dart';
import 'package:debrjournya/features/cv/data/file_sharer.dart';
import 'package:debrjournya/features/employer/company_screen.dart';
import 'package:debrjournya/features/language/language_screen.dart';
import 'package:debrjournya/features/onboarding/onboarding_screen.dart';
import 'package:debrjournya/features/posts/domain/post.dart';
import 'package:debrjournya/features/posts/employer/my_posts_screen.dart';
import 'package:debrjournya/features/posts/employer/new_post_screen.dart';
import 'package:debrjournya/features/posts/employer/post_admin_screen.dart';
import 'package:debrjournya/features/posts/employer/post_published_screen.dart';
import 'package:debrjournya/features/posts/student/feed_screen.dart';
import 'package:debrjournya/features/posts/student/post_card.dart';
import 'package:debrjournya/features/posts/student/post_details_screen.dart';
import 'package:debrjournya/features/role/role_screen.dart';
import 'package:debrjournya/features/settings/settings_screen.dart';
import 'package:debrjournya/features/splash/splash_screen.dart';
import 'package:debrjournya/features/student/availability_screen.dart';
import 'package:debrjournya/features/student/preferences_screen.dart';
import 'package:debrjournya/features/student/profile_screen.dart';
import 'package:debrjournya/features/student/skills_screen.dart';
import 'package:debrjournya/core/l10n/locale_provider.dart';
import 'package:debrjournya/core/push/push_service.dart';
import 'package:debrjournya/features/notifications/data/device_token_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'fake_push.dart';
import 'helpers.dart';

/// Advances time through page transitions. (pumpAndSettle would never
/// return: the animated mascot on some screens keeps moving.)
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _app({
  AuthRepository? auth,
  ProfileRepository? profiles,
  FakeBackend? backend,
  ListCache? cache,
  PushService? push,
  DeviceTokenRepository? tokens,
}) => ProviderScope(
  overrides: [
    if (cache != null) listCacheProvider.overrideWithValue(cache),
    if (push != null) pushServiceProvider.overrideWithValue(push),
    if (tokens != null) deviceTokenRepositoryProvider.overrideWithValue(tokens),
    sharedPreferencesProvider.overrideWithValue(testPrefs!),
    // E4: a quick PDF, a share sheet that does nothing.
    cvPdfMakerProvider.overrideWithValue(
      (cv) async => (bytes: Uint8List(2048), pages: 1),
    ),
    fileSharerProvider.overrideWithValue(_NoSharer()),
    geoProvider.overrideWithValue(testGeo),
    clockProvider.overrideWithValue(() => testNow),
    fakeBackendProvider.overrideWithValue(backend ?? testBackend()),
    authRepositoryProvider.overrideWithValue(
      auth ?? FakeAuthRepository(delay: Duration.zero),
    ),
    profileRepositoryProvider.overrideWithValue(
      profiles ?? FakeProfileRepository(),
    ),
  ],
  child: const DebrJournyaApp(),
);

class _NoSharer implements FileSharer {
  @override
  Future<void> sharePdf(Uint8List bytes, String fileName) async {}
}

Future<void> _passSplash(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await _settle(tester);
}

Finder get _email => find.byType(TextField).first;
Finder get _password => find.descendant(
  of: find.byType(PasswordField),
  matching: find.byType(TextField),
);

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first));

/// The location the router shows now.
String _route(WidgetTester tester) => _router(tester).state.matchedLocation;

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Retour').last);
  await _settle(tester);
}

/// Roles of the sample accounts (seeded in the backend, not chosen on A6).
class _SeedRoles implements ProfileRepository {
  _SeedRoles(this._auth);

  final AuthRepository _auth;

  @override
  Future<UserRole?> myRole() async => switch (_auth.currentUser?.id) {
    FakeSeed.student => UserRole.student,
    FakeSeed.employer => UserRole.employer,
    _ => null,
  };

  @override
  Future<void> setRole(UserRole role) async {}
}

/// [student] is a student, every other account an employer.
class _RoleOf implements ProfileRepository {
  _RoleOf(this._auth, this.student);

  final AuthRepository _auth;
  final String student;

  @override
  Future<UserRole?> myRole() async =>
      _auth.currentUser?.id == student ? UserRole.student : UserRole.employer;

  @override
  Future<void> setRole(UserRole role) async {}
}

void main() {
  setUpAll(loadAppFonts);

  final fr = lookupAppLocalizations(const Locale('fr'));

  testWidgets(
    'first launch in Arabic: language → onboarding → sign-up → code → role '
    '→ profile « later » → home → sign-out → sign-in → profile again',
    (tester) async {
      await resetPrefs();
      await tester.pumpWidget(_app());
      expect(find.byType(SplashScreen), findsOneWidget);

      await _passSplash(tester);
      await tester.tap(find.text('العربية'));
      await _settle(tester);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(OnboardingScreen))),
        TextDirection.rtl,
      );
      await tester.tap(find.text('تخطٍّ'));
      await _settle(tester);
      expect(find.byType(SignInScreen), findsOneWidget);

      // Sign-in → "create an account".
      await tester.ensureVisible(find.textContaining('ليس لديك حساب'));
      await tester.tapOnText(find.textRange.ofSubstring('أنشئ حسابًا'));
      await _settle(tester);
      expect(find.byType(SignUpScreen), findsOneWidget);

      await tester.enterText(_email, 'amina@exemple.com');
      await tester.enterText(_password, 'motdepasse');
      await tester.ensureVisible(find.textContaining('أوافق'));
      await tester.tapOnText(find.textRange.ofSubstring('أوافق'));
      await tester.pump();
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
      await _settle(tester);
      // No code to type: the new account goes straight to A6.
      expect(find.byType(CodeScreen), findsNothing);
      expect(find.byType(RoleScreen), findsOneWidget);

      await tester.tap(find.text('أبحث عن عمل'));
      await _settle(tester);
      expect(find.byType(StudentProfileScreen), findsOneWidget);
      expect(testPrefs!.getString(PrefKeys.role), 'student');

      // « Plus tard »: straight to the home, the profile waits.
      await tester.tap(find.text('لاحقًا'));
      await _settle(tester);
      expect(_route(tester), Routes.studentHome);
      expect(testPrefs!.getBool(PrefKeys.setupSkipped), isTrue);
      expect(find.byType(FeedScreen), findsOneWidget);

      // Sign-out sits in the « Profil » tab.
      await tester.tap(find.text('الملف').last);
      await _settle(tester);
      await tester.ensureVisible(find.text('تسجيل الخروج'));
      await tester.tap(find.text('تسجيل الخروج'));
      await _settle(tester);
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(testPrefs!.getString(PrefKeys.role), isNull);
      expect(testPrefs!.getBool(PrefKeys.setupSkipped), isNull);

      // Signing in again: the role comes back from the profile, and the
      // unfinished profile is offered again.
      await tester.enterText(_email, 'amina@exemple.com');
      await tester.enterText(_password, 'motdepasse');
      await tester.tap(find.byType(AppButton));
      await _settle(tester);
      expect(find.byType(StudentProfileScreen), findsOneWidget);
    },
  );

  testWidgets('an employer signs out, a new account signs up on the same '
      'phone: it gets A6 (not the employer\'s C1)', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });
    final auth = FakeAuthRepository(delay: Duration.zero);
    await tester.pumpWidget(
      _app(
        auth: auth,
        profiles: FakeProfileRepository(userId: () => auth.currentUser?.id),
      ),
    );
    await _passSplash(tester);

    Future<void> signUp(String email) async {
      await tester.ensureVisible(find.textContaining('Pas encore de compte'));
      await tester.tapOnText(find.textRange.ofSubstring('Créer un compte'));
      await _settle(tester);
      await tester.enterText(_email, email);
      await tester.enterText(_password, 'motdepasse');
      await tester.ensureVisible(find.textContaining('J’accepte'));
      await tester.tapOnText(find.textRange.ofSubstring('J’accepte les'));
      await tester.pump();
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
      await _settle(tester);
    }

    await signUp('cafe@exemple.com');
    expect(find.byType(RoleScreen), findsOneWidget);
    await tester.tap(find.text('Je recrute'));
    await _settle(tester);
    expect(find.byType(CompanyScreen), findsOneWidget);

    auth.expireSession();
    await _settle(tester);
    expect(find.byType(SignInScreen), findsOneWidget);

    await signUp('amina@exemple.com');
    expect(find.byType(CompanyScreen), findsNothing);
    expect(find.byType(RoleScreen), findsOneWidget);
  });

  testWidgets('without env/dev.json, closing and opening the app keeps the '
      'user signed in (home, not A4)', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });

    /// One launch of the app: new fakes on the phone's saved data.
    Future<FakeAuthRepository> launch() async {
      final auth = FakeAuthRepository(
        delay: Duration.zero,
        store: FakeStore(testPrefs!, 'auth'),
      );
      await tester.pumpWidget(
        _app(
          auth: auth,
          profiles: FakeProfileRepository(
            userId: () => auth.currentUser?.id,
            store: FakeStore(testPrefs!, 'roles'),
          ),
          backend: testBackend()..remember(FakeStore(testPrefs!, 'backend')),
        ),
      );
      await _passSplash(tester);
      return auth;
    }

    await launch();
    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.ensureVisible(find.textContaining('Pas encore de compte'));
    await tester.tapOnText(find.textRange.ofSubstring('Créer un compte'));
    await _settle(tester);
    await tester.enterText(_email, 'amina@exemple.com');
    await tester.enterText(_password, 'motdepasse');
    await tester.ensureVisible(find.textContaining('J’accepte'));
    await tester.tapOnText(find.textRange.ofSubstring('J’accepte les'));
    await tester.pump();
    await tester.ensureVisible(find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    await _settle(tester);
    await tester.tap(find.text('Je cherche du travail'));
    await _settle(tester);
    await tester.tap(find.text('Plus tard'));
    await _settle(tester);
    expect(_route(tester), Routes.studentHome);

    // The app is closed, then opened again.
    await tester.pumpWidget(const SizedBox());
    final auth = await launch();
    expect(auth.currentUser?.email, 'amina@exemple.com');
    expect(find.byType(SignInScreen), findsNothing);
    expect(_route(tester), Routes.studentHome);
  });

  testWidgets('student setup B1 → B2 → B3 saves the profile; the next launch '
      'opens the home', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: 'student',
    });
    const uid = 'fake-amina@exemple.com';
    final backend = testBackend();
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      signedIn: const AuthUser(id: uid, email: 'amina@exemple.com'),
    );
    await tester.pumpWidget(_app(auth: auth, backend: backend));
    await _passSplash(tester);
    expect(find.byType(StudentProfileScreen), findsOneWidget);

    await tester.enterText(textBoxOf('Nom complet'), 'Amina Cherif');
    await tester.enterText(textBoxOf('Téléphone'), '0770123456');
    Future<void> pick(String field, String query, String option) async {
      await tester.ensureVisible(selectBoxOf(field));
      await tester.tap(selectBoxOf(field));
      await _settle(tester);
      if (query.isNotEmpty) {
        await tester.enterText(find.byType(TextField).last, query);
        await _settle(tester);
      }
      await tester.tap(find.text(option).last);
      await _settle(tester);
    }

    await pick('Université', 'usthb', 'USTHB (Bab Ezzouar)');
    await pick('Filière', 'infor', 'Informatique');
    await pick('Année', '', 'Licence 3');
    await pick('Ville', 'bab ezz', 'Bab Ezzouar');
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.byType(StudentSkillsScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Caisse'));
    await tester.tap(find.text('Caisse'));
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.byType(StudentPreferencesScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Matin'));
    await tester.tap(find.text('Matin'));
    await tester.tap(find.text('Terminer et voir les offres'));
    await _settle(tester);
    expect(_route(tester), Routes.studentHome);
    final saved = await backend.student(uid);
    expect(saved!.onboarded, isTrue);
    expect(saved.fullName, 'Amina Cherif');
    expect(saved.skills, hasLength(1));
    expect(testPrefs!.getBool(PrefKeys.profileReady), isTrue);

    // Next launch: straight home, nothing asked again.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(auth: auth, backend: backend));
    await _passSplash(tester);
    expect(_route(tester), Routes.studentHome);
  });

  testWidgets('a student who skipped setup: « Postuler » opens B1 → B2 → B3, '
      'then back on the same post, which now goes on to B9', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: 'student',
      PrefKeys.setupSkipped: true,
    });
    const uid = 'fake-amina@exemple.com';
    final backend = testBackend();
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      signedIn: const AuthUser(id: uid, email: 'amina@exemple.com'),
    );
    await tester.pumpWidget(_app(auth: auth, backend: backend));
    await _passSplash(tester);
    expect(_route(tester), Routes.studentHome);
    expect(find.byType(FeedScreen), findsOneWidget);

    // No free slots yet: « Pour toi » is empty; « Tout » lists the posts.
    expect(find.text('Rien pour l’instant'), findsOneWidget);
    await tester.ensureVisible(find.text('Voir toutes les offres'));
    await _settle(tester);
    await tester.tap(find.text('Voir toutes les offres'));
    await _settle(tester);
    final post = tester.widget<PostCard>(find.byType(PostCard).first).post;
    await tester.ensureVisible(find.text('Voir').first);
    await tester.tap(find.text('Voir').first);
    await _settle(tester);
    expect(_route(tester), Routes.studentPost(post.id));
    expect(find.byType(PostDetailsScreen), findsOneWidget);

    await tester.tap(
      find.text(post.kind == PostKind.event ? 'Participer' : 'Postuler'),
    );
    await _settle(tester);
    expect(find.byType(StudentProfileScreen), findsOneWidget);

    await tester.enterText(textBoxOf('Nom complet'), 'Amina Cherif');
    await tester.enterText(textBoxOf('Téléphone'), '0770123456');
    Future<void> pick(String field, String query, String option) async {
      await tester.ensureVisible(selectBoxOf(field));
      await tester.tap(selectBoxOf(field));
      await _settle(tester);
      if (query.isNotEmpty) {
        await tester.enterText(find.byType(TextField).last, query);
        await _settle(tester);
      }
      await tester.tap(find.text(option).last);
      await _settle(tester);
    }

    await pick('Université', 'batna', 'Université Batna 2');
    await pick('Filière', 'infor', 'Informatique');
    await pick('Année', '', 'Licence 3');
    await pick('Ville', 'tazoult', 'Tazoult');
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await tester.ensureVisible(find.text('Caisse'));
    await tester.tap(find.text('Caisse'));
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await tester.ensureVisible(find.text('Matin'));
    await tester.tap(find.text('Matin'));
    await tester.tap(find.text('Terminer et voir les offres'));
    await _settle(tester);

    expect(_route(tester), Routes.studentPost(post.id));
    expect(find.byType(PostDetailsScreen), findsOneWidget);
    expect((await backend.student(uid))!.onboarded, isTrue);

    await tester.tap(
      find.text(post.kind == PostKind.event ? 'Participer' : 'Postuler'),
    );
    await _settle(tester);
    expect(_route(tester), Routes.applyTo(post.id));
  });

  testWidgets('student shell: the tabs, « Mes disponibilités » saves and '
      'refreshes the feed, sign-out forgets the saved feed', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: 'student',
      PrefKeys.profileReady: true,
    });
    final backend = testBackend();
    final cache = MemoryListCache();
    await tester.pumpWidget(
      _app(
        backend: backend,
        cache: cache,
        auth: FakeAuthRepository(
          delay: Duration.zero,
          signedIn: const AuthUser(
            id: FakeSeed.student,
            email: 'yasmine@exemple.com',
          ),
        ),
      ),
    );
    await _passSplash(tester);
    expect(_route(tester), Routes.studentHome);
    expect(find.byType(PostCard), findsWidgets);
    expect(cache.keys, isNotEmpty);

    for (final (tab, route) in [
      ('Candidatures', Routes.studentApplications),
      ('Mon CV', Routes.studentCv),
      ('Profil', Routes.studentProfile),
      ('Accueil', Routes.studentHome),
    ]) {
      await tester.tap(find.text(tab).last);
      await _settle(tester);
      expect(_route(tester), route);
    }

    unawaited(_router(tester).push(Routes.availability));
    await _settle(tester);
    expect(find.byType(AvailabilityScreen), findsOneWidget);
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(_route(tester), Routes.studentHome);
    expect(find.byType(PostCard), findsWidgets);

    await tester.tap(find.text('Profil').last);
    await _settle(tester);
    await tester.ensureVisible(find.text('Se déconnecter'));
    await tester.tap(find.text('Se déconnecter'));
    await _settle(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(cache.keys, isEmpty);
  });

  testWidgets('language chosen but onboarding not finished: back to A2', (
    tester,
  ) async {
    await resetPrefs({PrefKeys.languageCode: 'fr'});
    await tester.pumpWidget(_app());
    await _passSplash(tester);
    expect(find.byType(LanguageScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('signed-out returning user lands on sign-in', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });
    await tester.pumpWidget(_app());
    await _passSplash(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  for (final (problem, text) in [
    (LinkProblem.expired, fr.linkExpired),
    (LinkProblem.cancelled, fr.linkCancelled),
    (LinkProblem.failed, fr.commonUnexpectedError),
  ]) {
    testWidgets('a sign-in link that fails is explained: ${problem.name}', (
      tester,
    ) async {
      await resetPrefs({
        PrefKeys.languageCode: 'fr',
        PrefKeys.onboardingSeen: true,
      });
      final auth = FakeAuthRepository(delay: Duration.zero);
      await tester.pumpWidget(_app(auth: auth));
      await _passSplash(tester);
      auth.failLink(problem);
      await _settle(tester);
      expect(find.text(text), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
      await _settle(tester);
      expect(find.text(text), findsNothing);
    });
  }

  testWidgets('an old link opened by a signed-in user says nothing', (
    tester,
  ) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      signedIn: const AuthUser(id: FakeSeed.student),
    );
    await tester.pumpWidget(_app(auth: auth));
    await _passSplash(tester);
    auth.failLink(LinkProblem.expired);
    await _settle(tester);
    expect(find.text(fr.linkExpired), findsNothing);
  });

  testWidgets('signed-in user with a cached role opens on their home', (
    tester,
  ) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: 'employer',
      PrefKeys.profileReady: true,
    });
    await tester.pumpWidget(
      _app(
        auth: FakeAuthRepository(
          signedIn: const AuthUser(id: 'u1', email: 'cafe@exemple.com'),
        ),
      ),
    );
    await _passSplash(tester);
    expect(_route(tester), Routes.employerHome);
  });

  testWidgets('a session that ran out, then another account on the phone: its '
      'own role, none of the first account\'s lists', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      accounts: {'cafe@exemple.com': 'motdepasse1'},
      signedIn: const AuthUser(id: FakeSeed.student, email: 'a@exemple.com'),
    );
    final cache = MemoryListCache();
    await tester.pumpWidget(
      _app(auth: auth, profiles: _RoleOf(auth, FakeSeed.student), cache: cache),
    );
    await _passSplash(tester);
    expect(_route(tester), Routes.studentHome);
    expect(cache.keys, isNotEmpty);

    auth.expireSession();
    await _settle(tester);
    expect(find.byType(SignInScreen), findsOneWidget);

    await tester.enterText(_email, 'cafe@exemple.com');
    await tester.enterText(_password, 'motdepasse1');
    await tester.tap(find.byType(AppButton).first);
    await _settle(tester);
    expect(_route(tester), Routes.companySetup);
    expect(cache.keys, isEmpty);
  });

  testWidgets('employer without a business profile: C1 → home; the next '
      'launch opens the home', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: 'employer',
    });
    const uid = 'fake-nour@exemple.com';
    final backend = testBackend();
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      signedIn: const AuthUser(id: uid, email: 'nour@exemple.com'),
    );
    await tester.pumpWidget(_app(auth: auth, backend: backend));
    await _passSplash(tester);
    expect(find.byType(CompanyScreen), findsOneWidget);

    await tester.enterText(
      textBoxOf('Nom de l’établissement'),
      'Boutique Nour',
    );
    Future<void> pick(String field, String query, String option) async {
      await tester.ensureVisible(selectBoxOf(field));
      await tester.tap(selectBoxOf(field));
      await _settle(tester);
      if (query.isNotEmpty) {
        await tester.enterText(find.byType(TextField).last, query);
        await _settle(tester);
      }
      await tester.tap(find.text(option).last);
      await _settle(tester);
    }

    await pick('Type d’activité', '', 'Commerce / boutique');
    await pick('Wilaya', '05', '05 · Batna');
    await pick('Commune', 'batna', 'Batna');
    await tester.enterText(textBoxOf('Adresse'), 'Rue des Frères Guellil');
    await tester.enterText(textBoxOf('Téléphone de contact'), '0550112233');
    await tester.ensureVisible(find.text('Continuer'));
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(_route(tester), Routes.employerHome);
    expect((await backend.employer(uid))!.name, 'Boutique Nour');

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(auth: auth, backend: backend));
    await _passSplash(tester);
    expect(_route(tester), Routes.employerHome);
  });

  testWidgets('employer: C4 → C5 and C3 and back; an Aperçu publishes → '
      'Succès → C5; the tabs; « Entreprise » signs out', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: 'employer',
      PrefKeys.profileReady: true,
    });
    final backend = testBackend();
    await tester.pumpWidget(
      _app(
        backend: backend,
        auth: FakeAuthRepository(
          delay: Duration.zero,
          signedIn: const AuthUser(
            id: FakeSeed.employer,
            email: 'cafe@example.com',
          ),
        ),
      ),
    );
    await _passSplash(tester);
    expect(_route(tester), Routes.employerHome);
    expect(find.byType(MyPostsScreen), findsOneWidget);

    await tester.tap(find.text('Serveur·se en café'));
    await _settle(tester);
    expect(_route(tester), Routes.employerPost('p1'));
    expect(find.byType(PostAdminScreen), findsOneWidget);

    // F4: « Modifier » → C3 on this post → « Enregistrer » → C5, updated.
    await tester.tap(find.text('Modifier'));
    await _settle(tester);
    expect(_route(tester), Routes.editPost('p1'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Serveur·se en café'),
      'Serveur·se en terrasse',
    );
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(_route(tester), Routes.employerPost('p1'));
    expect(find.text('Serveur·se en terrasse'), findsOneWidget);
    expect(find.text('Annonce mise à jour.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await _settle(tester); // the notice fades out (it covers the back button)

    await _back(tester);
    expect(_route(tester), Routes.employerHome);

    await tester.tap(find.text('Publier'));
    await _settle(tester);
    expect(_route(tester), Routes.newPost);
    expect(find.byType(NewPostScreen), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.employerHome);

    // The form's own tests cover filling it; here, its draft goes on.
    unawaited(
      _router(tester).push(
        Routes.newPostPreview,
        extra: const PostDraft(
          kind: PostKind.job,
          title: 'Aide aux devoirs',
          category: PostCategory.tutoring,
          paid: true,
          payAmount: 800,
          payUnit: PayUnit.hour,
          schedule: Schedule.recurring(days: 6, start: 1080, end: 1200),
          communeId: FakeSeed.batna,
          address: 'Cité 500 logements, Batna',
          places: 1,
          description: 'Aider un élève de 4e en maths, deux soirs par semaine.',
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.widgetWithText(AppButton, 'Publier'));
    await _settle(tester);
    expect(find.byType(PostPublishedScreen), findsOneWidget);
    await tester.tap(find.text('Voir mon annonce'));
    await _settle(tester);
    expect(find.byType(PostAdminScreen), findsOneWidget);
    expect(find.text('Aide aux devoirs'), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.employerHome);
    expect(find.text('Aide aux devoirs'), findsOneWidget);

    for (final (tab, route) in [
      ('Candidats', Routes.employerCandidates),
      ('Alertes', Routes.employerAlerts),
      ('Entreprise', Routes.employerCompany),
    ]) {
      await tester.tap(find.text(tab));
      await _settle(tester);
      expect(_route(tester), route);
    }
    await tester.ensureVisible(find.text('Se déconnecter'));
    await tester.tap(find.text('Se déconnecter'));
    await _settle(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('forgot password: code → new password → home', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.profileReady: true,
    });
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      accounts: {'amina@exemple.com': 'ancien-mot'},
    );
    await tester.pumpWidget(
      _app(
        auth: auth,
        profiles: FakeProfileRepository(role: UserRole.student),
      ),
    );
    await _passSplash(tester);
    await tester.enterText(_email, 'amina@exemple.com');
    await tester.tap(find.text('Mot de passe oublié ?'));
    await _settle(tester);
    await tester.tap(find.byType(AppButton));
    await _settle(tester);
    expect(find.byType(CodeScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), FakeAuthRepository.code);
    await _settle(tester);
    expect(find.byType(NewPasswordScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nouveau-mot');
    await tester.tap(find.byType(AppButton));
    await _settle(tester);
    expect(_route(tester), Routes.studentHome);
  });

  testWidgets('the core loop on one backend: the café publishes (Aperçu → '
      'Succès → C5), a student applies (B4 → B7 → B9 → sent → B10), the café '
      'accepts (C4 → C5 → C6 → C7 → D3), she sees its number', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });
    const password = 'motdepasse';
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      accounts: {'yasmine@example.com': password, 'cafe@example.com': password},
    );
    await tester.pumpWidget(
      _app(backend: testBackend(), auth: auth, profiles: _SeedRoles(auth)),
    );
    await _passSplash(tester);
    expect(find.byType(SignInScreen), findsOneWidget);

    Future<void> signIn(String email) async {
      await tester.enterText(_email, email);
      await tester.enterText(_password, password);
      await tester.tap(find.byType(AppButton));
      await _settle(tester);
    }

    Future<void> signOut(String tab) async {
      await tester.tap(find.text(tab));
      await _settle(tester);
      await tester.ensureVisible(find.text('Se déconnecter'));
      await tester.tap(find.text('Se déconnecter'));
      await _settle(tester);
      expect(find.byType(SignInScreen), findsOneWidget);
    }

    // The café publishes « Aide aux devoirs » (C3's own tests cover filling
    // the form; its draft goes to the Aperçu).
    const title = 'Aide aux devoirs';
    await signIn('cafe@example.com');
    expect(_route(tester), Routes.employerHome);
    unawaited(
      _router(tester).push(
        Routes.newPostPreview,
        extra: const PostDraft(
          kind: PostKind.job,
          title: title,
          category: PostCategory.tutoring,
          paid: true,
          payAmount: 800,
          payUnit: PayUnit.hour,
          schedule: Schedule.recurring(days: 6, start: 1080, end: 1200),
          communeId: FakeSeed.batna,
          address: 'Cité 500 logements, Batna',
          places: 1,
          description: 'Aider un élève de 4e en maths, deux soirs par semaine.',
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.widgetWithText(AppButton, 'Publier'));
    await _settle(tester);
    expect(find.byType(PostPublishedScreen), findsOneWidget);
    await tester.tap(find.text('Voir mon annonce'));
    await _settle(tester);
    expect(find.byType(PostAdminScreen), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.employerHome);
    expect(find.text(title), findsOneWidget);
    await signOut('Entreprise');

    // Yasmine finds it (Jobs, newest first under « Tout ») and applies.
    await signIn('yasmine@example.com');
    expect(_route(tester), Routes.studentHome);
    await tester.tap(find.text('Jobs'));
    await _settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(UnderlineTabs<bool>),
        matching: find.text('Tout'),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text(title));
    await _settle(tester);
    expect(find.byType(PostDetailsScreen), findsOneWidget);
    await tester.tap(find.text('Postuler'));
    await _settle(tester);
    expect(find.byType(ApplyScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Libre le mardi soir.');
    await tester.tap(find.text('Confirmer et envoyer'));
    await _settle(tester);
    expect(find.byType(AppliedScreen), findsOneWidget);
    await tester.tap(find.text('Voir mes candidatures'));
    await _settle(tester);
    expect(_route(tester), Routes.studentApplications);
    expect(find.text('Actives (5)'), findsOneWidget);
    // Its card opens the post; back is the list again.
    await tester.tap(find.text(title));
    await _settle(tester);
    expect(find.byType(PostDetailsScreen), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.studentApplications);
    expect(find.byType(MyApplicationsScreen), findsOneWidget);
    await signOut('Profil');

    // The café opens her application from the post and accepts.
    await signIn('cafe@example.com');
    expect(_route(tester), Routes.employerHome);
    await tester.tap(find.text(title));
    await _settle(tester);
    await tester.tap(find.text('Voir les candidats'));
    await _settle(tester);
    expect(find.byType(ApplicantsScreen), findsOneWidget);
    await tester.tap(find.text('Yasmine B.'));
    await _settle(tester);
    expect(find.byType(ApplicantScreen), findsOneWidget);
    expect(find.text(fr.c7Quote('Libre le mardi soir.')), findsOneWidget);
    await tester.tap(find.text('Accepter'));
    await _settle(tester);
    await tester.tap(find.text('Oui, accepter'));
    await _settle(tester);
    expect(find.byType(ContactScreen), findsOneWidget);
    expect(find.text('0661 23 45 67'), findsOneWidget);
    await _back(tester);
    expect(find.byType(ApplicantScreen), findsOneWidget);
    expect(find.text('Voir le contact'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await _back(tester);
    }
    expect(_route(tester), Routes.employerHome);
    // One place, now taken: the post shows as filled.
    expect(find.text('Pourvue'), findsWidgets);
    // The « Candidats » tab lists every post's candidates.
    await tester.tap(find.text('Candidats'));
    await _settle(tester);
    expect(find.byType(ApplicantsScreen), findsOneWidget);
    expect(find.text('Yasmine B.'), findsOneWidget);
    await signOut('Entreprise');

    // Yasmine sees it accepted, with the café's number.
    await signIn('yasmine@example.com');
    await tester.tap(find.text('Candidatures'));
    await _settle(tester);
    final card = find.ancestor(
      of: find.text(title),
      matching: find.byType(ApplicationCard),
    );
    expect(
      find.descendant(of: card, matching: find.text('Acceptée')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: card, matching: find.text('Voir le contact')),
    );
    await _settle(tester);
    expect(find.byType(ContactScreen), findsOneWidget);
    expect(find.text('0661 98 76 54'), findsOneWidget);
  });

  /// The sample accounts, signed in from A4 on a tall phone.
  Future<FakeAuthRepository> signedInSample(
    WidgetTester tester,
    String email, {
    FakeBackend? backend,
    bool confirmEmail = false,
    PushService? push,
    DeviceTokenRepository? Function(AuthRepository auth)? tokens,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
    });
    const password = 'motdepasse';
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      confirmEmail: confirmEmail,
      accounts: {email: password},
    );
    await tester.pumpWidget(
      _app(
        backend: backend,
        auth: auth,
        profiles: _SeedRoles(auth),
        push: push,
        tokens: tokens?.call(auth),
      ),
    );
    await _passSplash(tester);
    await tester.enterText(_email, email);
    await tester.enterText(_password, password);
    await tester.tap(find.byType(AppButton));
    await _settle(tester);
    return auth;
  }

  testWidgets('F9: « Mon CV » → « Mes infos » → B1–B3 → back on E1; '
      '« Créer mon CV » → E3 → « Exporter » → E4', (tester) async {
    await signedInSample(tester, 'yasmine@example.com');
    await tester.tap(find.text('Mon CV').last);
    await _settle(tester);
    expect(_route(tester), Routes.studentCv);
    expect(find.byType(CvScreen), findsOneWidget);

    await tester.tap(find.text('Mes infos'));
    await _settle(tester);
    expect(find.byType(StudentProfileScreen), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Yasmine Belkacem'),
      'Yasmine B. Belkacem',
    );
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(_route(tester), Routes.studentCv);

    await tester.tap(find.text('Créer mon CV'));
    await _settle(tester);
    expect(find.byType(CvEditScreen), findsOneWidget);
    expect(find.text('Yasmine B. Belkacem'), findsOneWidget);
    await tester.tap(find.text('Exporter'));
    await _settle(tester);
    expect(find.byType(CvExportScreen), findsOneWidget);
    expect(find.text('Ton CV est prêt'), findsOneWidget);
    await _back(tester);
    expect(find.byType(CvEditScreen), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.studentCv);
  });

  testWidgets('B4: the avatar in the greeting opens the « Profil » tab', (
    tester,
  ) async {
    await signedInSample(tester, 'yasmine@example.com');
    expect(find.byType(FeedScreen), findsOneWidget);
    // The first initials on B4 are the student's own, in the greeting.
    await tester.tap(find.byType(InitialsTile).first);
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('D2 « Compte »: the e-mail is shown; changing it and the '
      'password; the next sign-in uses both', (tester) async {
    final auth = await signedInSample(tester, 'yasmine@example.com');
    await tester.tap(find.text('Profil').last);
    await _settle(tester);
    expect(find.text('yasmine@example.com'), findsOneWidget);

    await tester.tap(find.text('E-mail'));
    await _settle(tester);
    expect(_route(tester), Routes.accountEmail);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'yasmine.b@example.com');
    await tester.enterText(fields.at(1), 'faux');
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    await tester.enterText(fields.at(1), 'motdepasse');
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.text('Ton adresse e-mail a été modifiée.'), findsOneWidget);
    expect(find.text('yasmine.b@example.com'), findsOneWidget);

    await tester.tap(find.text('Mot de passe'));
    await _settle(tester);
    expect(_route(tester), Routes.accountPassword);
    await tester.enterText(find.byType(TextField).at(0), 'motdepasse');
    await tester.enterText(find.byType(TextField).at(1), 'nouveau-mdp');
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.text('Ton mot de passe a été modifié.'), findsOneWidget);

    await auth.signOut();
    await _settle(tester);
    expect(_route(tester), Routes.signIn);
    await tester.enterText(_email, 'yasmine@example.com');
    await tester.enterText(_password, 'nouveau-mdp');
    await tester.tap(find.byType(AppButton));
    await _settle(tester);
    expect(_route(tester), Routes.signIn, reason: 'the old address is gone');
    await tester.enterText(_email, 'yasmine.b@example.com');
    await tester.tap(find.byType(AppButton));
    await _settle(tester);
    expect(_route(tester), Routes.studentHome);
  });

  testWidgets('D2 « Compte » with « Confirm email » on: the new address gets '
      'a code; once checked, back on D2 with the new address', (tester) async {
    final auth = await signedInSample(
      tester,
      'yasmine@example.com',
      confirmEmail: true,
    );
    await tester.tap(find.text('Profil').last);
    await _settle(tester);
    await tester.tap(find.text('E-mail'));
    await _settle(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'yasmine.b@example.com');
    await tester.enterText(fields.at(1), 'motdepasse');
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(find.text('Confirme ta nouvelle adresse'), findsOneWidget);
    expect(auth.codesSent.last, (
      'yasmine.b@example.com',
      CodePurpose.emailChange,
    ));
    expect(auth.currentUser?.email, 'yasmine@example.com', reason: 'not yet');

    await tester.enterText(
      find.byType(TextField).first,
      FakeAuthRepository.code,
    );
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.text('Ton adresse e-mail a été modifiée.'), findsOneWidget);
    expect(find.text('yasmine.b@example.com'), findsOneWidget);
    expect(auth.currentUser?.email, 'yasmine.b@example.com');
  });

  testWidgets('D2 (student): « Modifier » → B1 → B2 → B3 « Enregistrer » → D2; '
      '« Langue » → A3 → back / Arabic; « Mes disponibilités »', (
    tester,
  ) async {
    await signedInSample(tester, 'yasmine@example.com');
    await tester.tap(find.text('Profil').last);
    await _settle(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Yasmine Belkacem'), findsOneWidget);

    // Editing: the saved profile, a back button, no « Plus tard ».
    await tester.tap(find.text('Modifier'));
    await _settle(tester);
    expect(find.byType(StudentProfileScreen), findsOneWidget);
    expect(find.text('Plus tard'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextField, 'Yasmine Belkacem'),
      'Yasmine B. Belkacem',
    );
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.byType(StudentSkillsScreen), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.byType(StudentPreferencesScreen), findsOneWidget);
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.text('Yasmine B. Belkacem'), findsOneWidget);

    // Backing out of an edit changes nothing.
    await tester.tap(find.text('Modifier le profil'));
    await _settle(tester);
    expect(find.byType(StudentProfileScreen), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.studentProfile);

    await tester.tap(find.text('Langue'));
    await _settle(tester);
    expect(find.byType(LanguageScreen), findsOneWidget);
    await _back(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.text('Réglages'), findsOneWidget);
    await tester.tap(find.text('Langue'));
    await _settle(tester);
    await tester.tap(find.text('العربية'));
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
    expect(find.text('الإعدادات'), findsOneWidget);

    await tester.tap(find.text('أوقات فراغي'));
    await _settle(tester);
    expect(find.byType(AvailabilityScreen), findsOneWidget);
    await tester.tap(find.byTooltip('رجوع').last);
    await _settle(tester);
    expect(_route(tester), Routes.studentProfile);
  });

  testWidgets('D2 (employer): « Modifier » → C1 « Enregistrer » → D2; '
      '« Supprimer mon compte » → A4, data gone', (tester) async {
    final backend = testBackend();
    await signedInSample(tester, 'cafe@example.com', backend: backend);
    await tester.tap(find.text('Entreprise'));
    await _settle(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Mes disponibilités'), findsNothing);

    await tester.tap(find.text('Modifier'));
    await _settle(tester);
    expect(find.byType(CompanyScreen), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Café Ezzahra'),
      'Café Ezzahra Centre',
    );
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(_route(tester), Routes.employerCompany);
    expect(find.text('Café Ezzahra Centre'), findsOneWidget);

    await tester.tap(find.text('Supprimer mon compte'));
    await _settle(tester);
    await tester.tap(find.text('Oui, supprimer'));
    await _settle(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(await backend.employer(FakeSeed.employer), isNull);
    expect(await backend.myPosts(FakeSeed.employer), isEmpty);
    expect(testPrefs!.getString(PrefKeys.role), isNull);
  });

  testWidgets('signing out offline still ends on A4 (the phone forgets the '
      'session first)', (tester) async {
    await resetPrefs({
      PrefKeys.languageCode: 'fr',
      PrefKeys.onboardingSeen: true,
      PrefKeys.role: UserRole.student.name,
      PrefKeys.profileReady: true,
    });
    final auth = FakeAuthRepository(
      delay: Duration.zero,
      signedIn: const AuthUser(
        id: FakeSeed.student,
        email: 'yasmine@example.com',
      ),
    );
    await tester.pumpWidget(_app(auth: auth));
    await _passSplash(tester);
    expect(_route(tester), Routes.studentHome);
    auth.offline = true;
    await tester.tap(find.text('Profil').last);
    await _settle(tester);
    await tester.ensureVisible(find.text('Se déconnecter'));
    await tester.tap(find.text('Se déconnecter'));
    await _settle(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(auth.currentUser, isNull);
  });
  group('push notifications', () {
    FakeDeviceTokenRepository tokensOf(AuthRepository auth) =>
        FakeDeviceTokenRepository(() => auth.currentUser!.id);

    testWidgets('home: the phone is registered for the account; a push '
        'while open shows over the page; tapping one opens « Mes '
        'candidatures »; signing out unregisters', (tester) async {
      final push = FakePushService();
      late FakeDeviceTokenRepository tokens;
      await signedInSample(
        tester,
        'yasmine@example.com',
        push: push,
        tokens: (auth) => tokens = tokensOf(auth),
      );
      expect(find.byType(FeedScreen), findsOneWidget);
      expect(push.asked, 1);
      expect(tokens.tokens, {'token-1': FakeSeed.student});
      expect(tokens.languages, {'token-1': 'fr'});

      const body = 'Ta candidature pour « Serveur » a été acceptée.';
      push.arrivals.add(
        const PushMessage(
          title: 'Candidature acceptée',
          body: body,
          target: PushTarget(PushKind.applicationAccepted, postId: 'p'),
        ),
      );
      await tester.pump();
      await _settle(tester);
      expect(find.text(body), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await _settle(tester);
      expect(find.text(body), findsNothing);

      push.taps.add(const PushTarget(PushKind.applicationAccepted));
      await _settle(tester);
      expect(_route(tester), Routes.studentApplications);

      await tester.tap(find.text('Profil').last);
      await _settle(tester);
      await tester.ensureVisible(find.text('Se déconnecter'));
      await tester.tap(find.text('Se déconnecter'));
      await _settle(tester);
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(tokens.tokens, isEmpty);
    });

    testWidgets('changing the language saves it with the token', (
      tester,
    ) async {
      late FakeDeviceTokenRepository tokens;
      await signedInSample(
        tester,
        'yasmine@example.com',
        push: FakePushService(),
        tokens: (auth) => tokens = tokensOf(auth),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FeedScreen)),
      );
      await container.read(localeProvider.notifier).choose(const Locale('ar'));
      await _settle(tester);
      expect(tokens.languages, {'token-1': 'ar'});
    });

    testWidgets('employer: a tapped « Nouvelle candidature » opens that '
        "post's applicants", (tester) async {
      final backend = testBackend();
      final push = FakePushService();
      await signedInSample(
        tester,
        'cafe@example.com',
        backend: backend,
        push: push,
        tokens: tokensOf,
      );
      final post = (await backend.myPosts(FakeSeed.employer)).first;
      push.taps.add(PushTarget(PushKind.applicationReceived, postId: post.id));
      await _settle(tester);
      expect(_route(tester), Routes.postCandidates(post.id));
    });

    // Seen on a phone: back in the app after the employer decided, B10 still
    // said « Envoyée » until pulled down (no push arrived).
    testWidgets('coming back to the app refreshes « Mes candidatures »', (
      tester,
    ) async {
      final backend = testBackend();
      await signedInSample(
        tester,
        'yasmine@example.com',
        backend: backend,
        push: FakePushService(),
        tokens: tokensOf,
      );
      await tester.tap(find.text('Candidatures').last);
      await _settle(tester);
      final accepted = find.text('Acceptée');
      final before = accepted.evaluate().length;

      final waiting = (await backend.myApplications(FakeSeed.student))
          .firstWhere((a) => a.status == ApplicationStatus.sent);
      await backend.decide(waiting.employerId, waiting.id, accept: true);

      // Home button, then back to the app (the order Android goes through).
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }
      await _settle(tester);
      expect(accepted.evaluate().length, before + 1);
    });

    testWidgets('permission refused: the app works, nothing registered', (
      tester,
    ) async {
      late FakeDeviceTokenRepository tokens;
      await signedInSample(
        tester,
        'yasmine@example.com',
        push: FakePushService(allowed: false),
        tokens: (auth) => tokens = tokensOf(auth),
      );
      expect(find.byType(FeedScreen), findsOneWidget);
      expect(tokens.tokens, isEmpty);
    });

    testWidgets('opened from a notification while closed: lands on it', (
      tester,
    ) async {
      await signedInSample(
        tester,
        'yasmine@example.com',
        push: FakePushService(
          launch: const PushTarget(PushKind.applicationDeclined),
        ),
        tokens: tokensOf,
      );
      expect(_route(tester), Routes.studentApplications);
    });
  });
}
