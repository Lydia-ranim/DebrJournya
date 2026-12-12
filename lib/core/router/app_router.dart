import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/cv/applicant_cv_screen.dart';
import '../../features/cv/cv_edit_screen.dart';
import '../../features/cv/cv_export_screen.dart';
import '../../features/cv/cv_screen.dart';
import '../../features/cv/cv_widgets.dart';
import '../../features/applications/contact_screen.dart';
import '../../features/applications/employer/applicant_screen.dart';
import '../../features/applications/employer/applicants_screen.dart';
import '../../features/applications/student/applied_screen.dart';
import '../../features/applications/student/apply_screen.dart';
import '../../features/applications/student/my_applications_screen.dart';
import '../../features/auth/code_screen.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/profile_repository.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/new_password_screen.dart';
import '../../features/auth/sign_in_screen.dart';
import '../../features/auth/sign_up_screen.dart';
import '../../features/employer/company_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/employer/data/employer_repository.dart';
import '../../features/employer/domain/employer_profile.dart';
import '../../features/language/language_screen.dart';
import '../../features/notifications/push_controller.dart';
import '../../features/notifications/push_scope.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/posts/data/post_repository.dart';
import '../../features/posts/domain/post.dart';
import '../../features/posts/employer/my_posts_screen.dart';
import '../../features/posts/employer/new_post_screen.dart';
import '../../features/posts/employer/post_admin_screen.dart';
import '../../features/posts/employer/suggestions_screen.dart';
import '../../features/posts/employer/post_preview_screen.dart';
import '../../features/posts/employer/post_published_screen.dart';
import '../../features/posts/student/feed_screen.dart';
import '../../features/posts/student/post_details_screen.dart';
import '../../features/role/role_screen.dart';
import '../../features/settings/change_email_screen.dart';
import '../../features/settings/change_password_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/employer_shell.dart';
import '../../features/shell/soon_tab.dart';
import '../../features/shell/student_shell.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/student/availability_screen.dart';
import '../../features/student/data/student_repository.dart';
import '../../features/student/domain/student_profile.dart';
import '../../features/student/preferences_screen.dart';
import '../../features/student/profile_screen.dart';
import '../../features/student/skills_screen.dart';
import '../../features/student/student_draft.dart';
import '../matching/week_grid.dart';
import '../l10n/app_localizations.dart';
import '../l10n/locale_provider.dart';
import '../storage/cache.dart';
import '../push/push_service.dart';
import '../storage/preferences.dart';
import '../supabase/supabase_config.dart';

/// Every route path, in one place. Screens navigate with `context.go(Routes.x)`.
abstract final class Routes {
  static const splash = '/';
  static const language = '/language';
  static const onboarding = '/onboarding';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';

  /// Code screen; `extra` is a [VerifyArgs].
  static const verify = '/verify';
  static const forgot = '/forgot';
  static const newPassword = '/new-password';
  static const role = '/role';
  static const studentHome = '/student';
  static const employerHome = '/employer';
  static const terms = '/terms';
  static const privacy = '/privacy';
  static const help = '/help';

  /// Student setup B1 → B2 (`/skills`) → B3 (`/preferences`), and the
  /// day-by-day grid opened from B3 (`/days`, `extra` = the [WeekGrid]).
  static const studentSetup = '/setup';
  static const setupSkills = '$studentSetup/skills';

  /// Employer setup: C1 « Ton entreprise ».
  static const companySetup = '/company';

  /// Employer tabs: « Annonces » is [employerHome] (C4); the others.
  static const employerCandidates = '/candidates';
  static const employerAlerts = '/alerts';
  static const employerCompany = '/business';

  /// C3 form, then its « Aperçu » (`extra` = the [PostDraft]).
  static const newPost = '$employerHome/new';
  static const newPostPreview = '$newPost/preview';

  /// F « Succès » after publishing, and C5 for one post.
  static String postPublished(String id) => '$employerHome/published/$id';

  // Student shell tabs (B4 is studentHome).
  static const studentApplications = '/applications';
  static const studentCv = '/cv';

  /// E3 (extra: the [CvSection] to open first) and E4.
  static const cvEdit = '$studentCv/edit';
  static const cvExport = '$studentCv/export';
  static const studentProfile = '/profile';

  /// D2 « Modifier » (student): B1 → B2 → B3 on the saved profile.
  static const editProfile = '$studentProfile/edit';
  static const editSkills = '$editProfile/skills';

  /// D2 « Modifier » (employer): C1 « Enregistrer » (extra: the profile).
  static const editCompany = '$employerCompany/edit';

  /// D2 « Langue »: A3, back to D2.
  static const settingsLanguage = '/settings/language';

  /// D2 « Compte »: change the e-mail / the password; pop true once done.
  static const accountEmail = '/settings/email';
  static const accountPassword = '/settings/password';

  /// « Mes disponibilités » for a student who finished setup.
  static const availability = '/availability';

  /// B7/B8 and B9 « Confirmer ».
  static String studentPost(String id) => '$studentHome/post/$id';
  static String applyTo(String id) => '${studentPost(id)}/apply';

  /// B9 « Candidature envoyée » (extra: the post).
  static String applied(String id) => '${studentPost(id)}/applied';

  /// B7 opened from B10 (stays in the « Candidatures » tab).
  static String applicationPost(String id) => '$studentApplications/post/$id';

  /// C6 for one post, from C5.
  static String postCandidates(String id) => '${employerPost(id)}/candidates';

  /// C8 « Candidats suggérés » for one post, from C5.
  static String postSuggestions(String id) => '${employerPost(id)}/suggestions';

  /// F4: C3 on a published post (extra: the [Post]).
  static String editPost(String id) => '${employerPost(id)}/edit';

  /// C7, from either C6.
  static String candidate(String applicationId) => '/candidate/$applicationId';

  /// F6: the CV joined to that application.
  static String candidateCv(String applicationId) =>
      '${candidate(applicationId)}/cv';

  /// D3, for both sides (the role on the phone says which).
  static String contact(String applicationId, String postId) =>
      '/contact/$applicationId?post=$postId';
  static String employerPost(String id) => '$employerHome/post/$id';

  /// Routes anyone may open; every other route needs a signed-in user.
  static const public = {
    splash,
    language,
    onboarding,
    signIn,
    signUp,
    verify,
    forgot,
    terms,
    privacy,
  };

  /// Screens from which a finished sign-in (password, Google, Facebook)
  /// moves on by itself.
  static const signingIn = {signIn, signUp, forgot};

  static String home(UserRole role) =>
      role == UserRole.student ? studentHome : employerHome;
}

/// Where a tapped notification leads: the post's applicants (employer) or
/// « Mes candidatures » (student).
String pushDestination(PushTarget target) => switch (target) {
  PushTarget(kind: PushKind.applicationReceived, :final postId?) =>
    Routes.postCandidates(postId),
  PushTarget(kind: PushKind.applicationReceived) => Routes.employerCandidates,
  _ => Routes.studentApplications,
};

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final prefs = ref.watch(sharedPreferencesProvider);

  UserRole? cachedRole() {
    final name = prefs.getString(PrefKeys.role);
    return name == null ? null : UserRole.values.byName(name);
  }

  /// Forgets what this phone keeps about an account: role, setup, saved
  /// lists (the next person on it must not see them).
  Future<void> forgetAccount() async {
    for (final key in PrefKeys.account) {
      await prefs.remove(key);
    }
    await ref.read(listCacheProvider).clear();
    ref.invalidate(studentDraftProvider);
  }

  /// A session may end without a sign-out (expired, revoked) and another
  /// account sign in: what is kept must be the signed-in account's own.
  Future<void> ownAccountOnly() async {
    final id = auth.currentUser?.id;
    if (id == null) return;
    final kept = prefs.getString(PrefKeys.accountId);
    if (kept != null && kept != id) await forgetAccount();
    await prefs.setString(PrefKeys.accountId, id);
  }

  /// Where a signed-in user belongs: A6 if no role yet, the profile setup
  /// if it isn't done (and wasn't put off), else their home. Uses what is
  /// cached on the device first, so the app opens offline.
  Future<String> signedInDestination() async {
    await ownAccountOnly();
    var role = cachedRole();
    if (role == null) {
      try {
        role = await ref.read(profileRepositoryProvider).myRole();
      } catch (_) {
        return Routes.role;
      }
      if (role == null) return Routes.role;
      await prefs.setString(PrefKeys.role, role.name);
    }
    if (prefs.getBool(PrefKeys.profileReady) ?? false) return Routes.home(role);
    if (role == UserRole.employer) {
      try {
        final company = await ref.read(employerRepositoryProvider).mine();
        if (company == null) return Routes.companySetup;
        await prefs.setBool(PrefKeys.profileReady, true);
      } catch (_) {
        // Offline: let them in; posting asks for the profile if missing.
      }
      return Routes.home(role);
    }
    if (prefs.getBool(PrefKeys.setupSkipped) ?? false) {
      return Routes.home(role);
    }
    try {
      final profile = await ref.read(studentRepositoryProvider).mine();
      if (profile?.onboarded ?? false) {
        await prefs.setBool(PrefKeys.profileReady, true);
        return Routes.home(role);
      }
      ref.read(studentDraftProvider.notifier).start(profile);
      return Routes.studentSetup;
    } catch (_) {
      // Offline: let them in; the profile is checked again when needed.
      return Routes.home(role);
    }
  }

  /// Where B1 « Passer » and B3 « Terminer » lead when the setup was opened
  /// from a post or the feed; null for the setup right after sign-up.
  String? setupReturn;

  /// Where the profile edit (B1 → B3) goes back to.
  String editReturn = Routes.studentProfile;

  Future<void> signOut(GoRouter router) async {
    // While the session still allows it: no more pushes to this phone.
    await ref.read(pushControllerProvider).deactivate();
    await forgetAccount();
    setupReturn = null;
    try {
      await auth.signOut();
    } catch (_) {
      // Offline: the session on the phone is gone already (it goes first);
      // the one on the server runs out by itself.
    }
    router.go(Routes.signIn);
  }

  /// Opens the profile setup (B1) for a student who put it off, and comes
  /// back to [from] once it's done (or put off again).
  Future<void> startSetup(GoRouter router, String from) async {
    StudentProfile? profile;
    try {
      profile = await ref.read(myStudentProfileProvider.future);
    } catch (_) {
      // Offline: start from a blank profile; saving checks again.
    }
    ref.read(studentDraftProvider.notifier).start(profile);
    setupReturn = from;
    unawaited(router.push(Routes.studentSetup));
  }

  void leaveSetup(GoRouter router) {
    final to = setupReturn ?? Routes.studentHome;
    setupReturn = null;
    // New free slots and skills change the matches.
    ref.invalidate(feedProvider);
    ref.invalidate(postDetailsProvider);
    router.go(to);
  }

  /// « Modifier mes disponibilités »: the grid of a finished profile, or the
  /// setup first (it asks for the free slots).
  Future<void> editAvailability(
    GoRouter router, {
    String from = Routes.studentHome,
  }) async {
    bool? onboarded;
    try {
      onboarded =
          (await ref.read(myStudentProfileProvider.future))?.onboarded ?? false;
    } catch (_) {
      // Offline: the grid screen shows the failure and « Réessayer ».
    }
    if (onboarded == false) return startSetup(router, from);
    unawaited(router.push(Routes.availability));
  }

  /// D2 « Modifier » (student): B1 → B2 → B3 on the saved profile, then back
  /// to D2; the setup itself if it was put off. Throws offline (D2 says so).
  /// [from] is where « Enregistrer » comes back to (E1 « Mes infos »: the CV).
  Future<void> editStudentProfile(
    GoRouter router, {
    String from = Routes.studentProfile,
  }) async {
    final profile = await ref.refresh(myStudentProfileProvider.future);
    if (profile == null || !profile.onboarded) {
      return startSetup(router, from);
    }
    editReturn = from;
    ref.read(studentDraftProvider.notifier).start(profile);
    unawaited(router.push(Routes.editProfile));
  }

  /// B3 « Enregistrer » after D2 « Modifier »: back to D2, matches redone.
  void leaveEdit(GoRouter router) {
    ref.invalidate(feedProvider);
    ref.invalidate(postDetailsProvider);
    final to = editReturn;
    editReturn = Routes.studentProfile;
    router.go(to);
  }

  /// Opens a D2 « Compte » screen; true once the change is made.
  Future<bool> changeAccount(GoRouter router, String path) async =>
      await router.push<bool>(path) ?? false;

  /// D2 « Modifier » (employer): C1 on the saved business. Throws offline.
  Future<void> editCompany(GoRouter router) async {
    final company = await ref.refresh(myEmployerProfileProvider.future);
    unawaited(
      company == null
          ? router.push(Routes.companySetup)
          : router.push(Routes.editCompany, extra: company),
    );
  }

  // The redirect only depends on who is signed in. Other auth events (the
  // e-mail changed, the session renewed) must not rebuild the pushed screens:
  // they would lose their arguments (the code screen its address).
  final refresh = _StreamListenable(
    auth.changes.map((user) => user?.id).distinct(),
  );
  ref.onDispose(refresh.dispose);

  // Screens above a tab bar (C3, C5…) go on the root navigator.
  final rootKey = GlobalKey<NavigatorState>();

  late final GoRouter router;

  /// B2 → B3 (→ the grid) after B1: the first setup under [base] =
  /// [Routes.studentSetup], or D2 « Modifier » under [Routes.editProfile]
  /// ([editing]: « Enregistrer », back to D2).
  List<RouteBase> studentSteps(String base, {required bool editing}) => [
    GoRoute(
      path: 'skills',
      parentNavigatorKey: rootKey,
      builder: (context, state) => StudentSkillsScreen(
        onBack: () => router.pop(),
        onNext: () => router.push('$base/preferences'),
      ),
    ),
    GoRoute(
      path: 'preferences',
      parentNavigatorKey: rootKey,
      builder: (context, state) => StudentPreferencesScreen(
        editing: editing,
        onBack: () => router.pop(),
        onDone: () => editing ? leaveEdit(router) : leaveSetup(router),
        onAdjustDays: (grid) =>
            router.push<WeekGrid>('$base/days', extra: grid),
      ),
    ),
    GoRoute(
      path: 'days',
      parentNavigatorKey: rootKey,
      redirect: (context, state) => state.extra is WeekGrid ? null : base,
      builder: (context, state) => AvailabilityScreen(
        initial: state.extra! as WeekGrid,
        onBack: () => router.pop(),
        onPicked: (grid) => router.pop(grid),
      ),
    ),
  ];

  router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    // Signed out (or session expired) on a signed-in screen → A4.
    redirect: (context, state) {
      if (auth.currentUser == null &&
          !Routes.public.contains(state.matchedLocation)) {
        return Routes.signIn;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => SplashScreen(
          onReady: () async {
            final seen = prefs.getBool(PrefKeys.onboardingSeen) ?? false;
            if (ref.read(localeProvider) == null) {
              router.go(Routes.language);
            } else if (auth.currentUser != null) {
              router.go(await signedInDestination());
            } else {
              router.go(seen ? Routes.signIn : Routes.onboarding);
            }
          },
        ),
      ),
      GoRoute(
        path: Routes.language,
        builder: (context, state) =>
            LanguageScreen(onChosen: () => router.go(Routes.onboarding)),
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (context, state) =>
            OnboardingScreen(onDone: () => router.go(Routes.signIn)),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => SignInScreen(
          onCreateAccount: () => router.push(Routes.signUp),
          onForgotPassword: (email) => router.push(Routes.forgot, extra: email),
          onNeedsCode: (email) => router.push(
            Routes.verify,
            extra: VerifyArgs(email, CodePurpose.signUp),
          ),
        ),
      ),
      GoRoute(
        path: Routes.signUp,
        builder: (context, state) => SignUpScreen(
          onBack: () => router.pop(),
          onSignIn: () => router.go(Routes.signIn),
          onCodeSent: (email) => router.push(
            Routes.verify,
            extra: VerifyArgs(email, CodePurpose.signUp),
          ),
          onOpenTerms: () => router.push(Routes.terms),
          onOpenPrivacy: () => router.push(Routes.privacy),
        ),
      ),
      GoRoute(
        path: Routes.verify,
        redirect: (context, state) =>
            state.extra is VerifyArgs ? null : Routes.signIn,
        builder: (context, state) {
          final args = state.extra! as VerifyArgs;
          return CodeScreen(
            email: args.email,
            purpose: args.purpose,
            previewCode: SupabaseConfig.isConfigured
                ? null
                : FakeAuthRepository.code,
            onChangeEmail: () => router.pop(),
            // A recovery sign-in opens the new-password screen through the
            // passwordRecovery stream; a sign-up moves on here.
            onVerified: switch (args.purpose) {
              CodePurpose.recovery => null,
              // Back to « Changer d’e-mail », which closes too.
              CodePurpose.emailChange => () => router.pop(true),
              CodePurpose.signUp => () async => router.go(
                await signedInDestination(),
              ),
            },
          );
        },
      ),
      GoRoute(
        path: Routes.forgot,
        builder: (context, state) => ForgotPasswordScreen(
          initialEmail: state.extra is String ? state.extra! as String : '',
          onBack: () => router.pop(),
          onCodeSent: (email) => router.push(
            Routes.verify,
            extra: VerifyArgs(email, CodePurpose.recovery),
          ),
        ),
      ),
      GoRoute(
        path: Routes.newPassword,
        builder: (context, state) => NewPasswordScreen(
          onDone: () async => router.go(await signedInDestination()),
        ),
      ),
      GoRoute(
        path: Routes.role,
        builder: (context, state) => RoleScreen(
          onChosen: (role) async => router.go(await signedInDestination()),
        ),
      ),
      GoRoute(
        path: Routes.studentSetup,
        builder: (context, state) => StudentProfileScreen(
          onSkip: () async {
            await prefs.setBool(PrefKeys.setupSkipped, true);
            leaveSetup(router);
          },
          onNext: () => router.push(Routes.setupSkills),
        ),
        routes: studentSteps(Routes.studentSetup, editing: false),
      ),
      GoRoute(
        path: Routes.companySetup,
        builder: (context, state) =>
            CompanyScreen(onDone: () => router.go(Routes.employerHome)),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => PushScope(
          onOpen: (target) => router.go(pushDestination(target)),
          child: EmployerShell(
            index: shell.currentIndex,
            onTab: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            child: shell,
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.employerHome,
                builder: (context, state) => MyPostsScreen(
                  onNewPost: () => router.push(Routes.newPost),
                  onOpenPost: (id) => router.push(Routes.employerPost(id)),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => NewPostScreen(
                      onBack: () => router.pop(),
                      onPreview: (draft) =>
                          router.push(Routes.newPostPreview, extra: draft),
                    ),
                    routes: [
                      GoRoute(
                        path: 'preview',
                        parentNavigatorKey: rootKey,
                        redirect: (context, state) =>
                            state.extra is PostDraft ? null : Routes.newPost,
                        builder: (context, state) => PostPreviewScreen(
                          draft: state.extra! as PostDraft,
                          onEdit: () => router.pop(),
                          onPublished: (id) =>
                              router.go(Routes.postPublished(id)),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'published/:id',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return PostPublishedScreen(
                        onViewPost: () => router.go(Routes.employerPost(id)),
                        onHome: () => router.go(Routes.employerHome),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'post/:id',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => PostAdminScreen(
                      postId: state.pathParameters['id']!,
                      onBack: () => router.canPop()
                          ? router.pop()
                          : router.go(Routes.employerHome),
                      onSeeCandidates: () => router.push(
                        Routes.postCandidates(state.pathParameters['id']!),
                      ),
                      onSeeSuggestions: () => router.push(
                        Routes.postSuggestions(state.pathParameters['id']!),
                      ),
                      onEdit: (post) async =>
                          await router.push<bool>(
                            Routes.editPost(post.id),
                            extra: post,
                          ) ??
                          false,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: rootKey,
                        redirect: (context, state) => state.extra is Post
                            ? null
                            : Routes.employerPost(state.pathParameters['id']!),
                        builder: (context, state) => NewPostScreen(
                          editing: state.extra! as Post,
                          onBack: () => router.pop(false),
                          onSaved: () => router.pop(true),
                        ),
                      ),
                      GoRoute(
                        path: 'suggestions',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return SuggestionsScreen(
                            postId: id,
                            onBack: () => router.canPop()
                                ? router.pop()
                                : router.go(Routes.employerPost(id)),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'candidates',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return ApplicantsScreen(
                            postId: id,
                            onBack: () => router.canPop()
                                ? router.pop()
                                : router.go(Routes.employerPost(id)),
                            onOpen: (a) => router.push(Routes.candidate(a.id)),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.employerCandidates,
                builder: (context, state) => ApplicantsScreen(
                  onOpen: (a) => router.push(Routes.candidate(a.id)),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.employerAlerts,
                builder: (context, state) => SoonTab(
                  icon: LucideIcons.bell,
                  text: AppLocalizations.of(context).soonAlerts,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.employerCompany,
                builder: (context, state) => SettingsScreen(
                  role: UserRole.employer,
                  onEditProfile: () => editCompany(router),
                  onLanguage: () => router.push(Routes.settingsLanguage),
                  onChangeEmail: () =>
                      changeAccount(router, Routes.accountEmail),
                  onChangePassword: () =>
                      changeAccount(router, Routes.accountPassword),
                  onHelp: (tab) => router.push(switch (tab) {
                    HelpTab.help => Routes.help,
                    HelpTab.privacy => Routes.privacy,
                    HelpTab.terms => Routes.terms,
                  }),
                  onSignOut: () => signOut(router),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootKey,
                    redirect: (context, state) => state.extra is EmployerProfile
                        ? null
                        : Routes.employerCompany,
                    builder: (context, state) => CompanyScreen(
                      initial: state.extra! as EmployerProfile,
                      editing: true,
                      onBack: () => router.pop(),
                      onDone: () => router.pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => PushScope(
          onOpen: (target) => router.go(pushDestination(target)),
          child: StudentShell(
            index: shell.currentIndex,
            onTab: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            child: shell,
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.studentHome,
                builder: (context, state) => FeedScreen(
                  onOpenPost: (post) =>
                      router.push(Routes.studentPost(post.id), extra: post),
                  onEditAvailability: () => editAvailability(router),
                  onOpenProfile: () => router.go(Routes.studentProfile),
                ),
                routes: [
                  GoRoute(
                    path: 'post/:id',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final extra = state.extra;
                      return PostDetailsScreen(
                        postId: id,
                        initial: extra is Post ? extra : null,
                        onBack: () => router.canPop()
                            ? router.pop()
                            : router.go(Routes.studentHome),
                        onApply: (post) =>
                            router.push(Routes.applyTo(id), extra: post),
                        onSetupNeeded: () =>
                            startSetup(router, Routes.studentPost(id)),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'apply',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          final extra = state.extra;
                          return ApplyScreen(
                            postId: id,
                            initial: extra is Post ? extra : null,
                            onBack: () => router.canPop()
                                ? router.pop()
                                : router.go(Routes.studentPost(id)),
                            onSent: (post) =>
                                router.go(Routes.applied(id), extra: post),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'applied',
                        parentNavigatorKey: rootKey,
                        // Opened without its post (restored): the list.
                        redirect: (context, state) => state.extra is Post
                            ? null
                            : Routes.studentApplications,
                        builder: (context, state) => AppliedScreen(
                          employerName: (state.extra! as Post).employerName,
                          onSeeApplications: () =>
                              router.go(Routes.studentApplications),
                          onKeepLooking: () => router.go(Routes.studentHome),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.studentApplications,
                builder: (context, state) => MyApplicationsScreen(
                  onOpen: (a) => router.push(Routes.applicationPost(a.postId)),
                  onOpenInvitation: (postId) =>
                      router.push(Routes.applicationPost(postId)),
                  onSeeContact: (a) =>
                      router.push(Routes.contact(a.id, a.postId)),
                  onBrowse: () => router.go(Routes.studentHome),
                ),
                routes: [
                  GoRoute(
                    path: 'post/:id',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return PostDetailsScreen(
                        postId: id,
                        onBack: () => router.canPop()
                            ? router.pop()
                            : router.go(Routes.studentApplications),
                        onApply: (post) =>
                            router.push(Routes.applyTo(id), extra: post),
                        onSetupNeeded: () =>
                            startSetup(router, Routes.applicationPost(id)),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.studentCv,
                builder: (context, state) => CvScreen(
                  onOpen: (section) =>
                      router.push(Routes.cvEdit, extra: section),
                  onEditProfile: () =>
                      editStudentProfile(router, from: Routes.studentCv),
                  onSetup: () => startSetup(router, Routes.studentCv),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => CvEditScreen(
                      initial: state.extra is CvSection
                          ? state.extra! as CvSection
                          : null,
                      onBack: () => router.canPop()
                          ? router.pop()
                          : router.go(Routes.studentCv),
                      onExport: () => router.push(Routes.cvExport),
                      onEditProfile: () =>
                          editStudentProfile(router, from: Routes.studentCv),
                    ),
                  ),
                  GoRoute(
                    path: 'export',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => CvExportScreen(
                      onBack: () => router.canPop()
                          ? router.pop()
                          : router.go(Routes.studentCv),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.studentProfile,
                builder: (context, state) => SettingsScreen(
                  role: UserRole.student,
                  onEditProfile: () => editStudentProfile(router),
                  onLanguage: () => router.push(Routes.settingsLanguage),
                  onChangeEmail: () =>
                      changeAccount(router, Routes.accountEmail),
                  onChangePassword: () =>
                      changeAccount(router, Routes.accountPassword),
                  onHelp: (tab) => router.push(switch (tab) {
                    HelpTab.help => Routes.help,
                    HelpTab.privacy => Routes.privacy,
                    HelpTab.terms => Routes.terms,
                  }),
                  onAvailability: () =>
                      editAvailability(router, from: Routes.studentProfile),
                  onSignOut: () => signOut(router),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => StudentProfileScreen(
                      onBack: () => router.pop(),
                      onNext: () => router.push(Routes.editSkills),
                    ),
                    routes: studentSteps(Routes.editProfile, editing: true),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/candidate/:id',
        builder: (context, state) => ApplicantScreen(
          applicationId: state.pathParameters['id']!,
          onBack: () => router.canPop()
              ? router.pop()
              : router.go(Routes.employerCandidates),
          onAccepted: (a) => router.push(Routes.contact(a.id, a.postId)),
          onSeeContact: (a) => router.push(Routes.contact(a.id, a.postId)),
          onOpenCv: (a) => router.push(Routes.candidateCv(a.id)),
        ),
        routes: [
          GoRoute(
            path: 'cv',
            builder: (context, state) => ApplicantCvScreen(
              applicationId: state.pathParameters['id']!,
              onBack: () => router.canPop()
                  ? router.pop()
                  : router.go(Routes.candidate(state.pathParameters['id']!)),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/contact/:id',
        builder: (context, state) {
          final role = cachedRole() ?? UserRole.student;
          return ContactScreen(
            applicationId: state.pathParameters['id']!,
            postId: state.uri.queryParameters['post'] ?? '',
            employerView: role == UserRole.employer,
            onBack: () =>
                router.canPop() ? router.pop() : router.go(Routes.home(role)),
          );
        },
      ),
      GoRoute(
        path: Routes.settingsLanguage,
        builder: (context, state) => LanguageScreen(
          onBack: () => router.pop(),
          onChosen: () => router.pop(),
        ),
      ),
      GoRoute(
        path: Routes.accountEmail,
        builder: (context, state) => ChangeEmailScreen(
          onBack: () => router.pop(),
          onCodeSent: (email) async =>
              await router.push<bool>(
                Routes.verify,
                extra: VerifyArgs(email, CodePurpose.emailChange),
              ) ??
              false,
          onDone: () => router.pop(true),
        ),
      ),
      GoRoute(
        path: Routes.accountPassword,
        builder: (context, state) => ChangePasswordScreen(
          onBack: () => router.pop(),
          onDone: () => router.pop(true),
        ),
      ),
      GoRoute(
        path: Routes.availability,
        builder: (context, state) => AvailabilityScreen(
          onBack: () => router.pop(),
          onSaved: () {
            ref.invalidate(feedProvider);
            router.pop();
          },
        ),
      ),
      // D5: the same screen on its three tabs (terms and privacy also before
      // sign-in, from the sign-up consent line).
      for (final (path, tab) in [
        (Routes.help, HelpTab.help),
        (Routes.privacy, HelpTab.privacy),
        (Routes.terms, HelpTab.terms),
      ])
        GoRoute(
          path: path,
          builder: (context, state) =>
              HelpScreen(initial: tab, onBack: () => router.pop()),
        ),
    ],
  );
  // A sign-in finishing on a sign-in screen (password, or Google/Facebook
  // coming back from the browser) opens A6 or the user's home. The code
  // screen navigates itself (a recovery code must lead to a new password).
  final signedInSub = auth.changes.listen((user) async {
    final here = router.state.matchedLocation;
    if (user != null && Routes.signingIn.contains(here)) {
      router.go(await signedInDestination());
    }
  });
  ref.onDispose(signedInSub.cancel);

  // Recovery code checked or reset link opened → choose a new password.
  final recoverySub = auth.passwordRecovery.listen(
    (_) => router.go(Routes.newPassword),
  );
  ref.onDispose(recoverySub.cancel);

  ref.onDispose(router.dispose);
  return router;
});

/// Lets go_router re-check its redirect whenever the auth state changes.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// What the code screen needs: the address and why the code was sent.
class VerifyArgs {
  const VerifyArgs(this.email, this.purpose);

  final String email;
  final CodePurpose purpose;
}
