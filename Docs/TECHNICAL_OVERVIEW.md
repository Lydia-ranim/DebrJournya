# DebrJournya — Technical overview

*« Le job qui s'adapte à ton emploi du temps »*

This document explains what the app does, how each feature is built, which technologies it uses, how the
database is designed and protected, and where the Bloc / Cubit classes are used and why. It describes the code
on `main` as of **13 December 2026**. For day-to-day working rules and the decisions log, see `CLAUDE.md`. For
the product spec, see `Docs/spec/DebrJournya_spec.md`.

---

## Contents

1. [The product in one page](#1-the-product-in-one-page)
2. [Technology stack](#2-technology-stack)
3. [Repository layout](#3-repository-layout)
4. [Architecture](#4-architecture)
5. [Start-up, navigation and the two shells](#5-start-up-navigation-and-the-two-shells)
6. [State management: Riverpod and Bloc / Cubit](#6-state-management-riverpod-and-bloc--cubit)
7. [Data layer: repositories, Supabase and the fake backend](#7-data-layer-repositories-supabase-and-the-fake-backend)
8. [The database (Supabase / PostgreSQL)](#8-the-database-supabase--postgresql)
9. [Storage on the phone](#9-storage-on-the-phone)
10. [Features and how each is built](#10-features-and-how-each-is-built)
11. [The match score](#11-the-match-score)
12. [Contact details: hidden until acceptance](#12-contact-details-hidden-until-acceptance)
13. [Push notifications](#13-push-notifications)
14. [Languages (French / Arabic, RTL)](#14-languages-french--arabic-rtl)
15. [Design system and the mascot](#15-design-system-and-the-mascot)
16. [Testing](#16-testing)
17. [Build, tooling and budgets](#17-build-tooling-and-budgets)
18. [Security and privacy summary](#18-security-and-privacy-summary)
19. [What is not built yet](#19-what-is-not-built-yet)

---

## 1. The product in one page

DebrJournya is an **Android-first Flutter app** that matches **Algerian university students** with flexible
work that fits around their timetable. There are three kinds of post:

| Kind | French | Meaning |
|---|---|---|
| `job` | Job | Recurring part-time work (for example, tutoring Tue/Thu 18–20 h) |
| `mission` | Mission | One shift, or a short run of shifts |
| `event` | Événement | An event, paid or **unpaid volunteering** (« Non rémunéré · Bénévolat ») |

There are **two roles, one per account**: the **student** and the **employer** (cafés, shops, associations,
event organisers).

**The core loop**

1. The student fills in a profile once (studies, commune, skills, languages) and a weekly availability grid.
2. The feed shows a **match %** for each post (availability, skills, distance).
3. The student applies in two taps, optionally with a CV.
4. The employer sees the applicants ranked by match, then accepts or refuses.
5. **Phone numbers are revealed only after acceptance.** Both sides then continue by phone call or WhatsApp.

There is **no in-app chat and no payment**: the app never handles wages. It runs in **French and Arabic (RTL)**,
both full languages from the first screen. Launch city: Algiers. The data covers all 58 wilayas.

---

## 2. Technology stack

### Client

| Area | Technology | Version (pubspec) | What it is used for |
|---|---|---|---|
| Framework | **Flutter** / **Dart** | Flutter 3.47.8, Dart 3.13.7 | The whole app. Material 3, Android only for now |
| Navigation | `go_router` | ^18.1.4 | Declarative routes, redirects, two `StatefulShellRoute`s (bottom navigation) |
| App-wide state and dependency injection | `flutter_riverpod` | ^3.5.0 | Repositories, session, language, lists (`Provider`, `NotifierProvider`, `FutureProvider(.family)`) |
| Per-screen logic | `flutter_bloc` | ^9.1.2 | `Cubit`s for forms and a `Bloc` for the e-mail code screen (§6) |
| Backend client | `supabase_flutter` | ^2.18.3 | Auth, PostgREST (tables and RPCs), Storage |
| Local database | `sqflite` + `path` | ^2.4.6 / ^1.9.1 | Offline copies of the feed, « Mes candidatures » and the student's profile |
| Device settings | `shared_preferences` | ^2.5.6 | Language, onboarding seen, cached role, CV settings, draft profile |
| Push | `firebase_core` + `firebase_messaging` | ^5.2.0 / ^17.1.0 | FCM tokens and incoming pushes. Configured from string resources, without the Gradle plugin |
| PDF | `pdf` | ^3.13.1 | Builds the CV PDF **on the phone** |
| Sharing | `share_plus` | ^13.3.1 | The system share sheet for the CV |
| File picking | `file_picker` | ^13.6.1 | Picks the student's own PDF (« CV importé ») |
| Links | `url_launcher` | ^6.3.3 | WhatsApp, phone call, mail (D3, D5) |
| HTTP | `http` | ^1.6.0 | Network error types (mapped in `core/backend/errors.dart`) |
| Icons | `lucide_icons_flutter` | ^4.0.5 | The mockups use Lucide. The `…Dir` variants mirror in Arabic |
| Vector images | `flutter_svg` | ^2.5.1 | SVG assets |
| Languages | `flutter_localizations` + `intl` | SDK / ^0.20.2 | ARB files, generated `AppLocalizations`, date and number formats |

**Dev tools:** `flutter_test`, `flutter_lints` ^6.0.0, `flutter_launcher_icons` ^0.14.4,
`flutter_native_splash` ^2.4.8, and `sqflite_common_ffi` ^2.4.7, which runs the SQLite tests on a computer.

**Bundled fonts:** **Manrope** (a variable font, for Latin) and **IBM Plex Sans Arabic** (500 and 700, for
Arabic, and also used for both scripts inside the CV PDF).

### Backend

| Area | Technology |
|---|---|
| Hosting | **Supabase**, project `DebrJournya` (ref `owqidxoazgcndjlcnano`, region eu-west-1) |
| Database | **PostgreSQL** with Row Level Security on every table and a `private` schema for helper functions |
| Auth | Supabase Auth: e-mail and password, with an **8-digit code e-mailed** through custom SMTP (Gmail). Google OAuth is built but hidden |
| API | PostgREST: table reads and writes plus SQL functions called as RPCs |
| Files | Supabase Storage: private bucket `cvs` (PDF only, 5 MB max) |
| Server code | One **Edge Function** (`supabase/functions/push`, Deno / TypeScript) that sends FCM pushes |
| Async HTTP from SQL | `pg_net` extension, with the push URL and shared secret kept in **Vault** |
| Push delivery | **Firebase Cloud Messaging** HTTP v1 API (service-account JSON kept as an Edge Function secret) |

---

## 3. Repository layout

```
/                          Flutter project root (package debrjournya)
├─ lib/
│  ├─ main.dart            starts the app: prefs, geo data, SQLite cache, Supabase, Firebase → ProviderScope
│  ├─ app.dart             MaterialApp.router, theme, locale
│  ├─ core/
│  │  ├─ backend/          errors.dart (typed exceptions + mapDbError), fake_backend.dart, fake_seed.dart,
│  │  │                    fake_store.dart, session.dart, clock.dart, rows.dart
│  │  ├─ catalog/          reference lists (skills, universities, activities…), stored by key
│  │  ├─ config/           features.dart (feature flags), app_info.dart
│  │  ├─ geo/              58 wilayas + communes, loaded from assets/data/communes.json
│  │  ├─ l10n/             app_fr.arb (template), app_ar.arb, generated AppLocalizations, locale_provider
│  │  ├─ matching/         match.dart, schedule.dart, week_grid.dart (the Dart side of the match score)
│  │  ├─ platform/         launcher.dart (url_launcher behind an interface)
│  │  ├─ push/             push_service.dart (Firebase behind an interface)
│  │  ├─ router/           app_router.dart (Routes + routerProvider)
│  │  ├─ storage/          cache.dart (SQLite), preferences.dart (PrefKeys)
│  │  ├─ supabase/         supabase_config.dart (URL + publishable key from --dart-define)
│  │  ├─ text/             contact_guard.dart, formatters, digits, text direction, accent folding
│  │  ├─ theme/            app_colors.dart, app_theme.dart, tokens.dart
│  │  └─ widgets/          ~55 shared widgets (buttons, fields, cards, sheets, nav bar, states…)
│  └─ features/
│     ├─ splash/ language/ onboarding/ mascot/       A1, A3, A2, Jobby
│     ├─ auth/       data/ domain/ logic/ widgets/   sign-in, sign-up, code, forgot / new password
│     ├─ role/                                       A6
│     ├─ student/    data/ domain/                   B1–B3, availability grid, draft
│     ├─ employer/   data/ domain/                   C1 company
│     ├─ posts/      data/ domain/ student/ employer/ widgets/   feed, details, C3/C4/C5/C8
│     ├─ applications/ data/ domain/ student/ employer/ widgets/ B9/B10, C6/C7, D3
│     ├─ cv/         data/ domain/                   E1/E3/E4, PDF, CV importé, employer CV view
│     ├─ notifications/ data/                        PushController, PushScope, device tokens
│     ├─ settings/   data/                           D2, change e-mail / password, account deletion
│     ├─ help/       data/ logic/                    D5 help / privacy / terms + contact form
│     └─ shell/                                      student and employer shells, brand frame
├─ supabase/
│  ├─ migrations/          15 SQL files: the database schema, applied in order
│  ├─ functions/push/      Edge Function (index.ts, fcm.ts, messages.ts, push_test.ts)
│  ├─ tests/rules.sql      business-rule tests run against the real schema (rolled back)
│  └─ seed/                demo_posts.sql, demo_wilayas.sql, qa_accounts.sql
├─ test/                   widget, golden, unit, lint and end-to-end tests (§16)
├─ tool/                   mockup comparison, logo rendering, Firebase config, Linux runner
├─ assets/                 fonts, brand PNGs, data/communes.json
├─ android/                applicationId com.debrjournya.debrjournya
└─ Docs/                   spec, designs (52 screens × light/dark), setup guides, this file
```

The app holds about **28,000 lines of Dart** in `lib/` (not counting generated localisation) and about
**10,600 lines** of tests.

---

## 4. Architecture

### Layers

```
┌──────────────────────────────────────────────────────────────────────┐
│ UI          Screens (ConsumerWidget / ConsumerStatefulWidget)        │
│             built only from core/widgets + tokens + ARB strings      │
├──────────────────────────────────────────────────────────────────────┤
│ Logic       Riverpod providers (app-wide state, lists, settings)     │
│             Bloc / Cubit (one screen's form or flow)  — features/*/logic
├──────────────────────────────────────────────────────────────────────┤
│ Domain      Plain Dart models: Post, Application, StudentProfile,     │
│             EmployerProfile, CvContent, WeekGrid, Schedule…           │
├──────────────────────────────────────────────────────────────────────┤
│ Data        Abstract repositories, each with two implementations:     │
│               • Supabase…Repository   (real backend)                  │
│               • Fake…Repository       (on the shared FakeBackend)     │
│             + ListCache (SQLite) + SharedPreferences                  │
├──────────────────────────────────────────────────────────────────────┤
│ Server      Supabase: Postgres (RLS, triggers, SQL functions),        │
│             Auth, Storage, Edge Function → FCM                        │
└──────────────────────────────────────────────────────────────────────┘
```

### Principles

- **The server is the source of truth.** Every business rule is enforced in PostgreSQL by constraints, Row Level
  Security, column grants and triggers. The app checks the same rules too, for a fast and friendly message,
  but never relies on its own check alone. Every rule also has a case in `supabase/tests/rules.sql`.
- **Feature-first folders.** Each feature owns its `data/`, `domain/`, `logic/` and screens.
- **Two backends behind one interface.** The app runs fully on fake data when `env/dev.json` is absent. This is
  how the UI is developed and how every widget test runs.
- **No context in logic.** Cubits and Blocs never import Flutter's `BuildContext` or the localisation classes.
  Errors are enums, and the screen turns them into text.

---

## 5. Start-up, navigation and the two shells

### `main()` (`lib/main.dart`)

1. Edge-to-edge system UI, the same on every Android version.
2. Loads `SharedPreferences`.
3. Loads the geography (58 wilayas and their communes, with coordinates) from `assets/data/communes.json`.
4. Opens the **SQLite cache** (`SqliteListCache.open()`), and removes the old prefs-based cache if one is left.
5. Registers the licence of the communes data.
6. If `SUPABASE_URL` and the publishable key were passed with `--dart-define-from-file=env/dev.json`, calls
   `Supabase.initialize(...)`, which also restores the saved session.
7. Starts Firebase push (`FirebasePushService.start()`), or a no-op service if the build has no Firebase config.
8. Runs `ProviderScope`, overriding `sharedPreferencesProvider`, `geoProvider`, `listCacheProvider` and
   `pushServiceProvider` with the real instances.

### Routing (`lib/core/router/app_router.dart`)

- `Routes` holds every path: `/`, `/language`, `/onboarding`, `/sign-in`, `/sign-up`, `/verify`, `/forgot`,
  `/new-password`, `/role`, `/setup…`, `/company`, `/student…`, `/employer…`, `/applications`, `/cv`,
  `/cv/edit`, `/cv/export`, `/candidate/:id`, `/candidate/:id/cv`, `/help`, `/privacy`, `/terms`, and so on.
- `routerProvider` builds one `GoRouter`, with a `refreshListenable` tied to the auth state.
- **Global redirect:** a signed-out user on a non-public route is sent to `/sign-in`. `Routes.public` lists the
  routes allowed before sign-in.
- **Splash decides the first screen** (`onReady`):
  - no language chosen yet → A3;
  - otherwise signed in → `signedInDestination()`;
  - otherwise onboarding not seen → A2;
  - otherwise → sign-in.
- **`signedInDestination()`:**
  1. Makes sure the cached data belongs to this account (`ownAccountOnly`, using `PrefKeys.accountId`).
  2. Finds the role: the cached role, else `profileRepository.myRole()`, else A6.
  3. **Employer:** no company yet → C1; otherwise employer home.
  4. **Student:** profile not onboarded → B1 (unless setup was skipped); otherwise student home.
  5. Offline, the user is let in with what is cached.
- **Two `StatefulShellRoute.indexedStack`s** keep each tab's own navigation stack:
  - **Student shell:** Accueil (B4) · Candidatures (B10) · Mon CV (E1) · Profil.
  - **Employer shell:** Annonces (C4) · Candidats (C6) · Alertes · Entreprise.
- Every tab shows the logo row at the top (`features/shell/brand_frame.dart`). Pushed screens have their own top
  bar.
- The Candidatures tab has a **badge**: the number of decisions newer than `decisionsSeen`.

---

## 6. State management: Riverpod and Bloc / Cubit

The app uses **two complementary tools**, with a clear split (decided 2026-12-10):

| Tool | Holds | Lifetime |
|---|---|---|
| **Riverpod 3** | What the whole app shares: the repositories, the session, the language, data lists, settings, the B1–B3 draft | App-wide (the `ProviderScope`) |
| **Bloc 9** (`Cubit` / `Bloc`) | The logic of **one screen** when it is more than a few fields: validation, the busy state, errors, one-off effects | Created in the screen's `initState`, closed in `dispose` |

### 6.1 Riverpod providers

| Provider | Type | Role |
|---|---|---|
| `sharedPreferencesProvider`, `geoProvider`, `listCacheProvider`, `pushServiceProvider` | `Provider` (overridden in `main`) | Platform singletons |
| `clockProvider`, `urlOpenerProvider`, `fileSharerProvider`, `pdfPickerProvider`, `cvPdfMakerProvider` | `Provider` | Small platform interfaces, replaced in tests |
| `localeProvider` | `NotifierProvider<LocaleController, Locale?>` | The saved language. Until one is chosen: Arabic on Arabic phones, French otherwise |
| `sessionAccountProvider` | `NotifierProvider<SessionAccount, String?>` | Id of the account whose data the app holds. **Every repository watches it**, so a new account reloads everything and never sees the previous account's data |
| `authRepositoryProvider`, `profileRepositoryProvider`, `studentRepositoryProvider`, `employerRepositoryProvider`, `postRepositoryProvider`, `applicationRepositoryProvider`, `suggestionRepositoryProvider`, `cvFileRepositoryProvider`, `supportRepositoryProvider`, `accountRepositoryProvider`, `deviceTokenRepositoryProvider` | `Provider` | Return the Supabase implementation if `SupabaseConfig.isConfigured`, otherwise the fake one |
| `feedProvider` | `FutureProvider.family<FeedResult, FeedQuery>` | B4 feed. Saves lists without a search in SQLite and serves them offline (`FeedResult.offline`) |
| `postDetailsProvider` | `FutureProvider.family<Post?, String>` | B7 / B8 |
| `myPostsProvider` | `FutureProvider<List<Post>>` | C4 / C5, with applicant counts |
| `myApplicationsProvider` | `FutureProvider<MyApplicationsResult>` | B10, cached offline |
| `applicantsProvider` | `FutureProvider.family<List<Applicant>, String?>` | C6 / C7: one post, or every post when `null` |
| `contactProvider` | `FutureProvider.family<Contact?, String>` | D3: the other side's name and phone, after acceptance only |
| `suggestionsProvider`, `myInvitationsProvider` | `FutureProvider(.family)` | C8 suggestions and the student's B10 « Invitations » |
| `myStudentProfileProvider`, `myEmployerProfileProvider` | `FutureProvider` | The signed-in user's own profile. The student profile is cached for offline use |
| `studentDraftProvider` | `NotifierProvider<StudentDraft, StudentProfile>` | The B1–B3 draft, saved to prefs as the user types |
| `cvSourceProvider` | `FutureProvider<CvSource>` | Everything the CV is built from |
| `cvExtrasProvider`, `cvAttachProvider` | `NotifierProvider` | The CV parts kept only on the phone, and « CV par défaut » |
| `cvFileNameProvider` | `FutureProvider<String?>` | Name of the uploaded PDF, if there is one |
| `decisionsSeenProvider`, `unseenDecisionsProvider` | `NotifierProvider` / `Provider<int>` | The Candidatures badge |
| `pushControllerProvider` | `Provider<PushController>` | Registers and unregisters the push token |
| `routerProvider` | `Provider<GoRouter>` | The router |

**How lists refresh:** after a write (apply, accept, publish, close), the screen calls `ref.invalidate(...)` on
the matching list provider. Coming back to the app (`AppLifecycleListener` in `PushScope`) and an incoming push
also invalidate « Mes candidatures », the applicants and the employer's posts.

### 6.2 Bloc / Cubit: where, which type and how

All the Bloc classes live in `features/<feature>/logic/`. There are **eight Cubits** (one abstract base with
six concrete auth forms, plus the D5 contact form) and **one Bloc**.

#### Summary

| Class | Type | File | Screen(s) | State |
|---|---|---|---|---|
| `AuthFormCubit` | **abstract `Cubit<AuthFormState>`** | `auth/logic/auth_form_cubit.dart` | base of the six below | `AuthFormState` |
| `SignInCubit` | `Cubit` (extends `AuthFormCubit`) | `auth/logic/auth_cubits.dart` | A4 Connexion | `AuthFormState` |
| `SignUpCubit` | `Cubit` | same | Inscription | `AuthFormState` |
| `ForgotPasswordCubit` | `Cubit` | same | Mot de passe oublié | `AuthFormState` |
| `NewPasswordCubit` | `Cubit` | same | Nouveau mot de passe | `AuthFormState` |
| `ChangeEmailCubit` | `Cubit` | same | D2 › Changer d’e-mail | `AuthFormState` |
| `ChangePasswordCubit` | `Cubit` | same | D2 › Changer le mot de passe | `AuthFormState` |
| `CodeBloc` | **`Bloc<CodeEvent, CodeState>`** (event-driven) | `auth/logic/code_bloc.dart` | A5 Code (sign-up, recovery, e-mail change) | `CodeState` |
| `ContactCubit` | `Cubit<ContactState>` | `help/logic/contact_cubit.dart` | D5 « Nous écrire » | `ContactState` |

**Why a Cubit for forms and a Bloc for the code screen:**

- A form is "call a method, get a new state". This is a Cubit: `submit(email, password)`.
- The code screen has **several independent triggers** that race each other:
  - the user typing;
  - « Vérifier »;
  - « Renvoyer le code »;
  - a **one-second timer** counting down to the resend.

  Modelling them as events (`CodeEdited`, `CodeSubmitted`, `CodeResendRequested` and the private `_Ticked`)
  makes each transition explicit and testable. That is the Bloc pattern.

#### `AuthFormCubit` — the shared base

```dart
abstract class AuthFormCubit extends Cubit<AuthFormState> {
  AuthFormCubit(this.auth) : super(const AuthFormState());
  final AuthRepository auth;

  void edited() => put(state.cleared);              // typing clears the errors
  void put(AuthFormState next) { if (!isClosed) emit(next); }   // safe after the screen closed
  Future<void> submitting(request, {known}) async { … }          // busy on → request → busy off
  void failed(Exception e, {known}) { … }  // NoConnection → offline++, TooManyRequests → notice, else unexpected
  Future<void> social(SocialProvider p) { … }                    // Google / Facebook browser sign-in
}
```

`AuthFormState` is immutable. It holds:

- `emailError`, `passwordError`, `newPasswordError`, `notice`: each an `AuthProblem?` enum value
  (`invalidEmail`, `wrongCredentials`, `wrongPassword`, `emailTaken`, `sameEmail`, `passwordTooShort`,
  `tooManyRequests`, `unexpected`);
- `busy`: shows the loader in the button;
- `offline`: a **counter**, bumped at each network failure, so the banner shows again even for two failures
  in a row;
- `accepted` / `filled`: sign-up only;
- `codeSentTo`: the address a code was sent to, so the screen opens A5;
- `done`: the change was made.

`copyWith` uses a `_keep` sentinel so that a field can be set back to `null`.

Each concrete Cubit only adds its `submit` method:

1. Validate locally (`Credentials.isEmail`, `isStrongEnough`).
2. Call the repository inside `submitting`.
3. Translate its own exceptions through `known:`. For example, `InvalidCredentialsException` becomes
   `passwordError: wrongCredentials`, and `EmailTakenException` becomes `emailError: emailTaken`.

Two special cases:

- **`SignInCubit`:** when the address was never confirmed, it sends a new code and sets `codeSentTo`.
- **`SignUpCubit`:** when the server returns no session (« Confirm email » on), it sets `codeSentTo`.

#### `CodeBloc` — the code screen

- **State (`CodeState`):** `code`, `left` (time until a resend is allowed), `wrongTries`,
  `problem` (`wrong` / `noTriesLeft` / `expired` / `tooMany` / `failed`), `busy`, `offline`, `verified`.
- **Derived values:** `triesLeft`, `locked`, `canVerify`, `canResend`.
- **Rules:**
  - 3 tries per code (`triesPerCode`). After the third wrong one the code is locked until a new one is sent.
  - A resend is allowed after 60 s (`resendAfter`). A resend resets the tries and restarts the countdown.
- The timer is a `Timer.periodic` that adds `_Ticked` events. It is cancelled when the countdown ends and in
  `close()`.
- The constructor takes the `CodePurpose` (`signUp`, `recovery`, `emailChange`), so the same Bloc serves all
  three flows.

#### `ContactCubit` — D5 « Nous écrire »

- **State:** `subject` (a `SupportSubject`), `problem` (`tooShort` / `tooMany` / `unexpected`), `busy`, and two
  counters: `offline`, and `sent`, which tells the screen to clear the box and say the message was sent.
- **Checks:** at least 10 characters, at most 2000. The **5 messages a day** limit comes from the server
  (`TooManyMessagesException`, raised by a trigger).

#### How a screen uses them (the pattern repeated everywhere)

```dart
class _SignInScreenState extends ConsumerState<SignInScreen> with AuthFormEffects {
  late final _cubit = SignInCubit(ref.read(authRepositoryProvider)); // repository from Riverpod

  @override
  void dispose() { _cubit.close(); super.dispose(); }

  @override
  Widget build(BuildContext context) => BlocConsumer<SignInCubit, AuthFormState>(
    bloc: _cubit,
    listener: authFormChanged,   // one-off effects: unfocus, offline banner, open the code screen
    builder: _page,              // draws fields, errors (authProblemText(l, state.emailError)), loader
  );
}
```

- **The repository comes from Riverpod (`ref.read`)**, so the Cubit is backend-agnostic: in tests and in the
  preview it receives the fake.
- **`BlocConsumer(bloc: _cubit)`**: the screen owns its Cubit. No `BlocProvider` is needed.
- **One-off effects** go through the listener. The `AuthFormEffects` mixin compares the previous state with the
  new one:
  - `busy` became true → close the keyboard;
  - `offline` changed → show « Pas de connexion »;
  - `codeSentTo` changed → push A5;
  - `done` became true → go back.
- **Errors are enums** that the screen turns into text with `authProblemText(l, problem)`, so the logic has no
  localisation dependency.

#### Tests

`test/unit/auth_cubits_test.dart` and `test/unit/code_bloc_test.dart` test the Cubits and the Bloc as plain Dart
against `FakeAuthRepository`. They cover wrong tries, locking, expiry, resend timing (with a fake clock), the
offline counter and every error mapping. The screens' widget tests then check the rendering.

**Good next candidates** for a Cubit, one per session: C3 Nouvelle annonce, B9 Postuler, C1 Entreprise. These
screens currently keep their state in `StatefulWidget` fields plus Riverpod.

---

## 7. Data layer: repositories, Supabase and the fake backend

### 7.1 Repositories

Each feature defines an **abstract repository**, a **Supabase implementation** and a **fake implementation**:

| Repository | Main methods | Supabase calls |
|---|---|---|
| `AuthRepository` | `signIn`, `signUp`, `sendCode`, `verifyCode`, `updatePassword`, `changeEmail`, `changePassword`, `signInWith`, `signOut`, `changes` stream | Supabase Auth (`signInWithPassword`, `signUp`, `verifyOTP`, `resend`, `resetPasswordForEmail`, `updateUser`, `signInWithOAuth`) |
| `ProfileRepository` | `myRole`, `setRole` | `profiles` table (column grants) |
| `StudentRepository` | `mine`, `save` (B1–B3, D2, « Visible par les employeurs ») | `student_profiles` upsert / select |
| `EmployerRepository` | `mine`, `save` | `employer_profiles` |
| `PostRepository` | `feed(query)`, `details`, `myPosts`, `create`, `update`, `close`, `availableStudents` | RPCs `feed`, `employer_posts`, `available_students`; `posts` insert / update |
| `ApplicationRepository` | `apply(postId, message, {cvLanguage, cvFile})`, `mine`, `applicants`, `markViewed`, `decide`, `contact` | `applications` insert / update; RPCs `my_applications`, `post_applicants`, `application_contact` |
| `SuggestionRepository` | `suggestions(postId)`, `invite`, `myInvitations` | RPCs `post_suggestions`, `my_invitations`; `invitations` insert |
| `CvFileRepository` | `mine`, `upload`, `remove`, `download` | Storage bucket `cvs` + `student_profiles.cv_file_name` |
| `SupportRepository` | `send(subject, message)` | `support_messages` insert |
| `AccountRepository` | `deleteAccount` | RPC `delete_my_account` |
| `DeviceTokenRepository` | `register(token, platform, locale)`, `unregister` | RPCs `register_device_token`, `unregister_device_token` |

### 7.2 Error mapping (`core/backend/errors.dart`)

Screens never see Supabase, socket or HTTP errors. Every Supabase call goes through `mapDbError`, which turns
them into the app's own exceptions:

- **Network** (`SocketException`, `TimeoutException`, `http.ClientException`, a retryable auth fetch without a
  status code) → `NoConnectionException`. An `AuthRetryableFetchException` **with** a 5xx status code is a
  `ServerException`, not « Pas de connexion ».
- **Database rules:** the trigger messages (`raise exception 'post_limit_reached'`…) and constraint names
  (`safe_text_no_contact`…) become `PostLimitException`, `ContactInfoException`, `PostNotOpenException`,
  `PostFullException`, `AlreadyAppliedException`, `ProfileIncompleteException`, `PostInPastException`,
  `UnpaidNeedsVerificationException`, `PostHasAcceptedException`, `PlacesBelowAcceptedException`,
  `TooManyMessagesException`.
- **Storage:** 413 → `CvFileTooBigException`; wrong MIME type → `CvFileNotPdfException`.
- **Anything else** → `ServerException(detail)`.

### 7.3 The fake backend (`core/backend/fake_backend.dart`)

`FakeBackend` is an in-memory stand-in for the database. It **enforces the same rules and raises the same
exceptions** as the SQL: the 3-post limit, contact blocking, status transitions, places, the 30 km « Pour toi »
filter, the match score, and so on. Every call takes the caller's user id, like `auth.uid()`.

- **Tests** use `testBackend()`: Batna sample data only, so the goldens never move.
- **The preview app** (no `env/dev.json`) uses `FakeBackend.seeded(nationwide: true)`: about 25 employers and
  posts and about 20 students in 11 more wilayas (`FakeNation`).
- **`FakeStore`** saves accounts, session, roles, profiles and an uploaded CV (as base64) in prefs under
  `fake.*`, so the preview keeps you signed in between launches.
- **Limits:** the fakes can hide server differences. That is why every rule also has a case in
  `supabase/tests/rules.sql`.

### 7.4 Switching accounts safely

`sessionAccountProvider` tracks the signed-in user id, and every repository provider `ref.watch`es it. When a
different account signs in, all repositories and the lists depending on them are rebuilt. At sign-out the app:

- clears every account-bound pref (`PrefKeys.account`);
- empties the SQLite cache;
- clears the CV extras;
- unregisters the push token.

The next person on the phone starts clean.

---

## 8. The database (Supabase / PostgreSQL)

### 8.1 Migrations

The schema lives only in `supabase/migrations/`, applied in order. **The live database is never changed by hand**:
every change is a migration file, committed and applied.

| # | File | What it adds |
|---|---|---|
| 1 | `20261127170000_profiles.sql` | `profiles` table, RLS, `touch_updated_at()`, `private` schema, sign-up trigger `on_auth_user_created` → `private.handle_new_user()` |
| 2 | `20261127170100_profiles_role_guard.sql` | Role set once: column grant + `guard_profile_update()` trigger (replaces `set_role()`) |
| 3 | `20261127190000_profiles_phone_from_profile.sql` | Phone typed in the profile (B1 / C1), format checked |
| 4 | `20261128085000_geo.sql` | `wilayas`, `communes` (read-only reference data) |
| 5 | `20261128085500_geo_compact.sql` | Trims commune names out of the DB (the app has them) |
| 6 | `20261128090000_geo_seed.sql` | The 58 wilayas and all communes with coordinates |
| 7 | `20261128091000_marketplace.sql` | `safe_text` domain, `student_profiles`, `employer_profiles`, `posts`, `applications`, RLS, column grants, visibility helpers, new-post and post-update triggers |
| 8 | `20261128092000_matching.sql` | Match score functions, application triggers, RPCs `feed`, `my_applications`, `employer_posts`, `post_applicants`, `application_contact`, `available_students`, `delete_my_account` |
| 9 | `20261129020000_rule_fixes.sql` | Stronger contact detection, accent-insensitive search (`private.fold`), freeing the place when an accepted student deletes their account |
| 10 | `20261210120000_push.sql` | `pg_net`, `device_tokens`, `notifications`, notify triggers, `send_push` |
| 11 | `20261210130000_support_messages.sql` | `support_messages` + 5 a day limit |
| 12 | `20261210140000_edit_post.sql` | Editing a post: wider column grants, new `guard_post_update` |
| 13 | `20261210150000_cv_attached.sql` | `applications.cv_language`, `post_applicants` returns it |
| 14 | `20261212090000_optional_description_nearby_feed.sql` | Optional post description, « Pour toi » limited to 30 km |
| 15 | `20261212120000_cv_upload_suggestions.sql` | « CV importé » (bucket `cvs`, `cv_file_name`, `applications.cv_file`), C8 suggestions, `invitations`, `visible_to_employers` |

### 8.2 Tables

All tables are in `public`, with **RLS enabled on every one**. `anon` has no access at all; `authenticated`
gets only the grants listed.

#### `profiles` — one row per auth user

| Column | Type | Notes |
|---|---|---|
| `id` | uuid PK → `auth.users` (cascade) | Created by the sign-up trigger |
| `phone` | text | `+213[567]xxxxxxxx`, typed in B1 / C1. **Private until acceptance** |
| `role` | text | `student` / `employer`. **Set once** (guard trigger) |
| `locale` | text | `fr` / `ar` |
| `created_at`, `updated_at` | timestamptz | |

#### `wilayas` and `communes` — reference data

- `wilayas(code, name_fr, name_ar, lat, lng)`.
- `communes(id, wilaya_code, lat, lng)`. The coordinates of each commune centre are used for distances.
- **Students are only ever located at commune level.**

#### `student_profiles`

| Column | Constraint |
|---|---|
| `full_name` | `safe_text`, 2–60 characters |
| `university`, `field_of_study` | `safe_text`, 1–120 / 1–80 |
| `study_year` | `l1 l2 l3 m1 m2 phd other` |
| `commune_id` | FK → `communes` (indexed) |
| `languages` | ⊆ `{ar, fr, en, ber}` |
| `bio` | `safe_text`, ≤ 160 |
| `skills` | text[]: ≤ 10, ≤ 400 characters in total, no contact info |
| `work_types` | ⊆ `{part_time, full_time, contract}` |
| `availability` | **integer bitmask, 28 bits** (7 days × 4 slots, see §11), 0 … 268435455 |
| `onboarded` | bool: finished B1–B3 |
| `cv_file_name` | the uploaded PDF's name, or null |
| `visible_to_employers` | bool, default true (C8 suggestions) |

#### `employer_profiles`

- `name` (`safe_text`, 2–60).
- `activity` (`food`, `shop`, `association`, `events`, `individual`, `other`).
- `commune_id`.
- `address` (`safe_text`, 3–120, **exact**: employers' addresses are public).
- `description` (≤ 300).
- `verified`: set by the team until C2 exists.

#### `posts`

| Column | Notes |
|---|---|
| `employer_id` | FK, cascade |
| `kind` | `job` / `mission` / `event` |
| `title` | `safe_text`, 3–80 |
| `category` | `service`, `events`, `tutoring`, `sales`, `other` |
| `paid`, `pay_amount`, `pay_unit` | `posts_pay`: paid ⇒ amount and unit present; unpaid ⇒ both null. `posts_unpaid_events_only`: only events may be unpaid |
| `schedule` | `once` (with `date_start`, optional `date_end` ≤ 60 days later) or `recurring` (`days` bitmask, bit 0 = Monday) |
| `start_time`, `end_time` | different; `end < start` means past midnight |
| `commune_id`, `address` | exact place |
| `places` | 1–50 |
| `skills`, `languages` | as for students |
| `description` | `safe_text`, **optional**, ≤ 1000 |
| `status` | `open` / `filled` / `closed` (« Ouverte / Pourvue / Fermée ») |
| `accepted_count` | maintained by triggers only |

Indexes: `employer_id`, `commune_id`, and a **partial index** on `created_at desc where status = 'open'` for the
feed.

#### `applications`

| Column | Notes |
|---|---|
| `post_id`, `student_id` | FK (cascade); **unique** together (`applications_once`) |
| `message` | `safe_text`, ≤ 300, optional |
| `status` | `sent → viewed → accepted / declined` |
| `match` | 0–100, **computed by the server** when the student applies (C6 sorts by it) |
| `cv_language` | `fr` / `ar` / null: the drawn CV joined, in that language |
| `cv_file` | bool: the uploaded PDF joined. Constraint `applications_cv_one`: never both |
| `created_at`, `viewed_at`, `decided_at` | set by triggers |

#### `invitations` (C8)

`(post_id, student_id)` primary key, plus `created_at`.

#### `notifications`

`user_id`, `kind` (`application_received` / `application_accepted` / `application_declined`), `application_id`,
`post_id`, `post_title` (copied, so the push still reads well after an edit), `created_at`, `read_at`.

#### `device_tokens`

`token` PK, `user_id`, `platform` (`android` / `ios`), `locale`, `updated_at`. **No direct access**: only through
the two RPCs.

#### `support_messages` (D5)

`user_id`, `subject` (`application`, `post`, `account`, `bug`, `other`), `message` (10–2000 characters),
`created_at`. **Insert only**: users can never read them; the team reads them in the dashboard.

### 8.3 Row Level Security policies

| Table | Select | Insert | Update / delete |
|---|---|---|---|
| `profiles` | own row **or the other side of an accepted application** (`private.accepted_counterpart`) | (trigger) | own row; columns `locale`, `phone`, `role` (set once) |
| `student_profiles` | own row **or a student who applied to one of my posts** | own row, role must be `student` | own row |
| `employer_profiles` | everyone signed in (employer pages are public) | own row, role must be `employer` | own row |
| `posts` | `status = 'open'` **or** mine **or** I applied to it | `employer_id = me` | mine |
| `applications` | mine as student **or** on my post | `student_id = me` | employer of the post (status only) |
| `invitations` | the student invited **or** the post owner | post owner **and** `private.can_invite(post, student)` | — |
| `notifications` | own | (trigger) | own (`read_at` only) |
| `support_messages` | none | own | — |
| `storage.objects` (bucket `cvs`) | own folder **or** `private.cv_file_joined(folder)` | own folder, role must be `student` | own folder |

**Column-level grants** complete RLS. For example, `applications` grants `update (status)` only, and `posts`
grants insert and update on the content columns but never on `accepted_count`. A user therefore can't write a
system column even on their own row.

**Visibility helpers** are `SECURITY DEFINER` functions in the non-exposed `private` schema. Using them inside
policies avoids recursive policy loops:

- `owns_post`, `applied_to`, `applied_to_my_post`;
- `accepted_counterpart`, `cv_file_joined`, `can_invite`;
- `my_role`, `today()`, which gives the date in `Africa/Algiers`.

### 8.4 Triggers: where the business rules live

| Trigger | Table / event | Rule enforced |
|---|---|---|
| `on_auth_user_created` → `private.handle_new_user` | `auth.users` insert | Creates the `profiles` row |
| `profiles_guard_update` | `profiles` update | The role can be set once only (the phone format is the check constraint `profiles_phone_format`) |
| `*_touch_updated_at` | profiles update | `updated_at = now()` |
| `posts_check_new` → `private.check_new_post` | `posts` before insert | Employer profile and phone required; **unpaid needs a verified employer**; no date in the past; **max 3 open, current posts** (with `pg_advisory_xact_lock` so two parallel inserts can't both pass); forces `status = 'open'`, `accepted_count = 0` |
| `posts_guard_update` → `private.guard_post_update` | `posts` before update | Users may only **close** a post. When editing: no change on a closed post; **once someone is accepted, the dates, hours and pay are locked**; places can't go below `accepted_count`; switching to unpaid needs verification; status recomputed (`filled` / `open`). Runs at trigger depth 1 only, so the accept trigger can still update the post |
| `applications_check_new` → `private.check_new_application` | `applications` before insert | Post open, not over and not full (row locked `FOR UPDATE`); student onboarded with a phone; **computes and stores the match %**; forces `status = 'sent'` |
| `applications_check_cv_file` | `applications` before insert | `cv_file = true` only if the student uploaded a PDF |
| `applications_on_update` → `private.on_application_update` | `applications` before update | Allowed transitions only (`sent→viewed/accepted/declined`, `viewed→accepted/declined`); sets `viewed_at` / `decided_at`; **accepting takes a place** and the last place marks the post `filled` |
| `applications_on_delete` | `applications` delete | An accepted student who leaves frees the place |
| `applications_notify_received` / `_decided` | `applications` after insert / status update | Writes a `notifications` row (employer ← new application; student ← accepted / declined) |
| `notifications_send_push` → `private.send_push` | `notifications` after insert | Calls the Edge Function through `pg_net` (URL + secret from Vault). Sent after commit; errors only log a warning, so a push can never block an application |
| `support_messages_check` | `support_messages` before insert | Max 5 messages per user per day |

Errors raised by triggers use stable names (`post_limit_reached`, `post_full`, `invalid_transition`…).
`mapDbError` turns them into typed exceptions (§7.2).

### 8.5 SQL functions called by the app (RPCs)

All app-facing functions are **`SECURITY INVOKER`**, so RLS still applies. When they need to read across users,
they call a narrow `private` definer helper that returns only what is allowed.

| Function | Used by | Returns |
|---|---|---|
| `feed(p_kind, p_for_you, p_category, p_search, p_communes, p_id, p_limit, p_offset)` | B4, B7 / B8 | Open, current posts with employer name / verified, `distance_km`, `match`, `matching_cells`, `applied`. Search is accent-insensitive (`private.fold`) on title, description and employer name, or matching commune ids. **`p_for_you`: only posts with availability overlap > 0 and ≤ 30 km**, sorted by match; « Tout »: everything, newest first. Max 100 rows |
| `my_applications()` | B10 | The student's applications with post and employer info |
| `employer_posts()` | C4 / C5 | The employer's posts with `applicants` and `new_applicants` counts |
| `post_applicants(p_post)` | C6 / C7 / employer CV | Applicants (profile fields, **never phone or e-mail**), message, status, match, matching cells, `cv_language`, `cv_file` |
| `application_contact(p_application)` | D3 | Name + phone of the other side, **only when `status = 'accepted'`** |
| `available_students(...)` | C3 preview | **A count only**: onboarded students within 10 km who are free on these slots |
| `post_suggestions(p_post)` | C8 | Up to 30 visible students ≤ 30 km, free on some slot, not applied: `short_name` (« Lina B. »), studies, commune, match, invited |
| `my_invitations()` | B10 « Invitations » | Open posts the student was invited to and hasn't applied to |
| `register_device_token`, `unregister_device_token` | push | Upsert / delete this phone's token |
| `delete_my_account()` | D2 | Deletes the `auth.users` row; **everything else follows by cascade** (Law 18-07) |

### 8.6 Storage

- **Bucket `cvs`:** private, `file_size_limit = 5 MB`, `allowed_mime_types = {application/pdf}`.
- **Path:** `<student id>/cv.pdf`.
- **Policies:** the student reads and writes only their own folder. An employer may read a file only while an
  application to one of their posts has `cv_file = true` (`private.cv_file_joined`).

### 8.7 The Edge Function `push`

- **Code:** `supabase/functions/push/` (Deno / TypeScript), deployed with `--no-verify-jwt`. It is protected
  instead by the shared header `x-push-secret`, compared in constant time.
- **Steps:**
  1. Reads the notification and the user's `device_tokens` with the service role.
  2. Gets an OAuth access token from the Firebase service-account JSON.
  3. Sends one FCM v1 message per phone, **in that phone's language** (`messages.ts`).
  4. **Deletes tokens FCM reports as dead.**
- **Secrets** live in the dashboard only: `PUSH_SECRET`, `FCM_SERVICE_ACCOUNT`.
- **Tests:** 9 tests in `push_test.ts` (`node --test`).

### 8.8 Seeds and the rules test

- **`supabase/tests/rules.sql`:** one `DO` block that creates test users, then runs **numbered cases as
  different users** (setting the JWT claims):
  - the 3-post limit, contact blocking, status transitions;
  - RLS visibility, places, the 30 km feed;
  - CV file access, invitations;
  - **parity vectors** shared with the Dart unit tests (match score, contact guard), so Dart and SQL can't drift.

  It always ends by raising its report (« rules: N/N OK »), so **everything is rolled back**.
- **`seed/demo_posts.sql`, `seed/demo_wilayas.sql`:** demo employers and posts around Algiers and in 10 more
  wilayas, plus demo students. The accounts can't sign in (`raw_user_meta_data.demo = true`).
- **`seed/qa_accounts.sql`:** QA accounts for teammates (`…@debrjournya.test`). **The password is a placeholder**:
  the repo is public.

---

## 9. Storage on the phone

### 9.1 SQLite (`core/storage/cache.dart`, `sqflite`)

The file is `debrjournya.db`, opened in `main()`. There are two tables:

```sql
CREATE TABLE cached_lists (list TEXT PRIMARY KEY, saved_at INTEGER NOT NULL);
CREATE TABLE cached_rows  (list TEXT NOT NULL REFERENCES cached_lists(list) ON DELETE CASCADE,
                           position INTEGER NOT NULL, row TEXT NOT NULL,
                           PRIMARY KEY (list, position));
```

- **What is cached:**
  - **feed pages** without a search, under the key `feed|<kind|tab|category…>`;
  - **« Mes candidatures »**;
  - **the student's own profile** (`student_profile`), for the greeting, « Mon CV » and Réglages offline.
- **Format:** each row is the server's JSON. `writeList` replaces a list in one transaction with a batch insert.
- **How it is used:** the providers try the network first. On `NoConnectionException` they serve the cached copy
  with an « offline » flag, and the screen shows a banner. This meets the spec: the feed and the student's
  applications must open offline.
- **Sign-out:** `clear()` empties it.
- **Tests:** `MemoryListCache` in widget tests. `test/unit/cache_test.dart` runs the real SQLite code through
  `sqflite_common_ffi`.

### 9.2 SharedPreferences (`core/storage/preferences.dart`)

| Key | Content |
|---|---|
| `languageCode` | chosen language |
| `onboardingSeen` | A2 done |
| `accountId` | which account the cached data belongs to |
| `role` | cached role (fast routing) |
| `profileReady`, `setupSkipped` | routing shortcuts |
| `studentDraft` | B1–B3 draft as typed (survives the app being killed) |
| `cvExtras` | CV parts kept **only on the phone** (summary, hand-added experiences, interests, CV language) |
| `cvAttach` | « CV par défaut » toggle |
| `decisionsSeen` | date of the last decision seen (Candidatures badge) |
| `fake.*` | preview-only backend data (`FakeStore`) |

Everything in `PrefKeys.account` is cleared at sign-out.

---

## 10. Features and how each is built

Screen IDs match the design files (`Docs/design/`). « F » numbers are the spec features.

### F1 — Language, onboarding, sign-in, role

| Screen | Implementation |
|---|---|
| **A1 Splash** | Animated Jobby mascot (§15) and a loader; waits `max(bootstrap, 1.8 s)` then routes. The launcher icon and native splash are rendered from the same painter |
| **A3 Langue** | Two cards, each in its own language and direction (`lookupAppLocalizations(Locale('ar'))` inside its own `Directionality`). Saves `localeProvider` |
| **A2 Onboarding ×3** | `CustomPainter` illustrations coloured from theme tokens; « Passer » / « Commencer » set `onboardingSeen` |
| **Sign-in / sign-up** | E-mail + password; `SignInCubit` / `SignUpCubit` (§6). Terms checkbox on sign-up. Google and Facebook buttons exist but are hidden (`Features.googleLogin = false`, `facebookLogin = false`) |
| **A5 Code** | 8 boxes (`Credentials.codeLength`, which must equal « Email OTP length » in the dashboard); `CodeBloc`; 3 tries, resend after 60 s, « Code expiré » told apart from « Code incorrect » by the code's age |
| **Forgot / new password** | A recovery code by e-mail, then `NewPasswordCubit` |
| **A6 Role** | Writes `profiles.role` once (the server refuses any later change) |

### F2 / F3 — Student profile, skills, availability

- **B1 Profil (1/3):**
  - name, university and field (searchable pickers, `showPickerSheet`), year, wilaya / commune, languages, bio
    (≤ 160), phone;
  - the phone accepts `0661…`, `661…` or `+213…`, shows as `0661 23 45 67` and is stored as `+213…`;
  - live contact-info check on the bio (`ContactGuard`).
- **B2 Compétences (2/3):** catalogue chips by section, plus custom skills stored as `~text`. Max 10.
- **B3 Préférences (3/3):** work types and preferred moments.
- **Mes disponibilités:** a **7 × 4 grid** (`WeekGrid`: days × matin / après-midi / soir / nuit), stored as one
  28-bit integer.
- **The draft** lives in `studentDraftProvider` and is saved to prefs as the user types. It is cleared at the end
  of B3 and at sign-out.

### F4 — Employer: company, posts, the 3-post limit

- **C1 Ton entreprise:** name, activity, wilaya / commune, exact address, phone, description.
- **C3 Nouvelle annonce:**
  - kind, title, category;
  - paid with amount and unit, or « Non rémunéré » (events only, verified employers only);
  - single date or recurring days, start / end time, address prefilled, places, skills, languages;
  - optional description.
- **C3 Aperçu:** the feed card as students will see it, a summary, and « N étudiants à moins de 10 km
  disponibles » (`available_students`, a count only).
- **Success page**, then **C4 Mes annonces** (filters: Toutes / Ouvertes / Pourvues / Fermées; « x/y pourvues »)
  and **C5 Détail** (stats, Voir les candidats, Candidats suggérés, Modifier, Clôturer).
- **Edit a post:** C3 in edit mode, saved directly. The server's `guard_post_update` locks dates, hours and pay
  once someone is accepted.
- **3 open posts max:** checked in the UI and enforced by `check_new_post` with an advisory lock.

### F5 — Feed, match %, search, details

- **B4 Accueil:**
  - greeting, search, segmented Jobs / Missions / Événements, tabs **« Pour toi » / « Tout »**, category chips,
    post cards;
  - a card shows the logo, title, employer + verified badge, **match % pill**, tags, schedule, place and pay
    (or « Non rémunéré »).
- **« Pour toi »:** posts within **30 km** (`feedMaxKm`, the same constant in SQL) **and** with some
  availability overlap, best match first.
- **« Tout »:** every open post nationwide, newest first.
- **Search:**
  - accent-insensitive (`private.fold` in SQL, `fold.dart` in Dart);
  - matches the title, description and employer name;
  - commune names are matched in the app (it knows the names) and sent as ids.
- **States:** skeleton while loading, empty feed, no result, error with retry, offline copy with a banner.
- **B7 Détail offre / B8 bénévolat:** full post, highlighted matching slots (`matching_cells`), « Postuler ».

### F6 — Apply, statuses, applicants, CV attached

- **B9 Confirmer:** profile summary, the matching availability, a « petit mot » (optional, ≤ 300, no contact
  details), and the CV choice:
  - **the CV drawn on the phone** → `cv_language = fr | ar`;
  - **my own PDF** → `cv_file = true`, offered only while one is uploaded;
  - **« Ne pas joindre de CV »**.

  The choice is preset from « CV par défaut ». The server computes and stores the match %.
- **B10 Mes candidatures:**
  - Actives / Passées, with status pills (Envoyée, Vue, Acceptée, Refusée), and « Invitations » at the top;
  - an accepted card offers « Voir le contact » → D3;
  - cached for offline use;
  - the tab badge counts decisions newer than `decisionsSeen`.
- **C6 Candidats:** sorted by « Meilleure correspondance » (the stored match) or « Plus récents ». Opening an
  applicant (C7) marks the application `viewed`.
- **C7 Détail du candidat:** message, skills, matching slots, the CV card, then Refuser / Accepter:
  - « Voir » on a drawn CV opens `/candidate/:id/cv`, which **draws the CV on the employer's phone** from
    `post_applicants` (no phone or e-mail);
  - « Voir » on an uploaded PDF downloads it from `cvs` and opens the system sheet; the file name is hidden.

  Accepting takes a place, and the last place marks the post « Pourvue » (server trigger).

### F7 — Contact revealed only after acceptance

**D3 Contact révélé** calls `application_contact`, which returns a row only for an `accepted` application. RLS on
`profiles` hides the phone until then (`accepted_counterpart`). The screen offers WhatsApp and a phone call
(`url_launcher`). See §12 for how contact details are blocked in free text before acceptance.

### F9 — CV (E1 / E3 / E4) and « CV importé »

- **The CV content:** the profile, plus « via DebrJournya » experiences (accepted applications that have
  started; unpaid ones show as « Bénévolat »), plus `CvExtras`.
- **`CvExtras` stays only on the phone**, in prefs: a changed summary, hand-added experiences, interests, the CV
  language.
- **E1 Mon CV:** completeness ring (`CvProgress`), sections, a thumbnail, and « Ton propre CV (PDF) »
  (`cv_file_card.dart`: import / replace / remove; 5 MB max; warns that the employer sees the file as it is,
  contact details included).
- **E3 Aperçu & édition:** tap a section to edit it; FR or AR.
- **E4 Export & partage:** the PDF is built **on the phone** (`cv_pdf.dart`, the `pdf` package, A4, IBM Plex
  Sans Arabic for both scripts), then shared with `share_plus`. There is also the « CV par défaut » toggle.
- **Mixed scripts:** short mixed-script lines go through `directionRuns`, because the pdf package drops spaces at
  script changes. Phone numbers are isolated so they don't reverse in Arabic.

### C8 — Suggested candidates and invitations

- **The list:** for an open post, `post_suggestions` returns up to 30 onboarded, visible students within 30 km
  who are free on some of its slots and haven't applied yet, best match then nearest.
- **What is shown:** a **short name** (« Lina B. »), studies, the **commune name**, the match %, and « Libre … »
  slots.
- **Inviting:** « Inviter à postuler » inserts into `invitations`. The policy re-checks with
  `private.can_invite`, so an employer can only invite a student the list actually shows.
- **Opting out:** students can leave the list in D2 (« Visible par les employeurs »).

### F9 / D — Settings, help, account

- **D2 Réglages:** language, profile, availability, account (« Changer d’e-mail », « Changer le mot de passe »,
  both re-checking the current password), visibility, help / privacy / terms, sign out, **delete my account**
  (`delete_my_account`, cascades everything).
- **D5 Aide / Confidentialité / CGU:** one screen with three tabs, FAQ and texts. « Nous écrire » uses
  `ContactCubit` and saves to `support_messages` (5 a day). Before sign-in the form is replaced by « Connecte-toi
  pour nous écrire ».

---

## 11. The match score

```
match = round(100 × (0.5 × availabilityFit + 0.3 × skillsFit + 0.2 × distanceFit))
```

| Part | Definition |
|---|---|
| **availabilityFit** | The share of the post's minutes that fall inside the student's free slots, over the weekdays the post happens on |
| **skillsFit** | The share of required skills the student has (case-insensitive); 1 when none are required |
| **distanceFit** | `max(0, 1 − km / 15)`: 1 at 0 km, 0 from 15 km |

**The availability grid:**

- 7 days × 4 slots, with bit = `day × 4 + slot` (day 0 = Monday).
- Slots: matin 8–12 h, après-midi 12–17 h, soir 17–22 h, nuit 22–6 h.
- A shift that passes midnight is handled by checking the day before and the day after (`o = -1 … 1`).
- The cells used are returned too (`matching_cells`), so B7 and C7 can highlight them.

**The post's weekdays:**

- recurring → the `days` mask;
- single date or date range → the weekdays it covers (all 7 if it lasts 7 days or more).

**Distance:** the haversine distance between the student's **commune centre** and the post's commune
(`private.km`). The student's exact position is never used.

**Two implementations, kept in sync:**

- **Dart:** `lib/core/matching/match.dart`, used by the fake backend and the UI.
- **SQL:** `private.availability`, `skills_fit`, `km`, `match_score`, which give the real values.
- The same **test vectors** run in `test/unit/matching_test.dart` and in `supabase/tests/rules.sql`.

---

## 12. Contact details: hidden until acceptance

The rule is that no phone number, e-mail, link or @handle may be exchanged before an application is accepted.
It is enforced in **three places**:

1. **The database (authoritative):**
   - The domain `public.safe_text` has a check `not public.has_contact_info(value)`. Every free-text column
     uses it: bio, names, address, post title and description, application message.
   - Skills arrays are checked the same way.
   - The regex catches:
     - `+213` / `00213` numbers, mobiles `0[5-7]…`, landlines, any run of 9 or more digits;
     - e-mails, `http(s)://`, `www.`, common domains, `@handles`;
     - numbers disguised with spaces, dots, dashes, `/ , ( )`;
     - Arabic-Indic digits, which are translated first.
2. **The app:** `core/text/contact_guard.dart` uses the same patterns plus extra tolerance (dates and times are
   blanked first so « 05/12/2026 08:00 » passes). Fields show the error as you type.
3. **Access rules:** the phone sits in `profiles`, readable only by its owner or the accepted counterpart.
   `post_applicants` never returns phone or e-mail, and the employer's copy of the CV is drawn without them.

The one known exception is « CV importé »: the student's own PDF is shared as they made it. The app warns them
on E1, and C7 hides the file name.

---

## 13. Push notifications

There are **three pushes only**: a new application → the employer; accepted / refused → the student.

```
applications INSERT/UPDATE
   └─ trigger notify_application_* ──► INSERT public.notifications
                                          └─ trigger send_push ──► pg_net HTTP POST (after commit)
                                                                     └─ Edge Function « push »
                                                                          ├─ reads notification + device_tokens
                                                                          ├─ FCM v1, text in each phone's language
                                                                          └─ deletes dead tokens
```

**On the phone:**

- `PushScope` wraps both shells.
- `PushController.activate()` runs once a user with a role is home: it asks for permission, gets the FCM token,
  registers it with the app language and follows token renewals.
- It re-registers when the language changes, and `deactivate()` unregisters the token before sign-out.
- A push while the app is open shows as an in-page banner and refreshes the lists.
- Tapping a push opens C6 for that post (employer) or B10 (student).
- **Firebase config:** `google-services.json` → `tool/firebase_android_values.py` → `res/values/firebase.xml`.
  Both files are gitignored; there is no Gradle plugin.
- **Verified** on a Galaxy A15 (Android 16) against the live project on 2026-12-12.

---

## 14. Languages (French / Arabic, RTL)

- **ARB files:** `lib/core/l10n/app_fr.arb` (the template) and `app_ar.arb`; `flutter gen-l10n` generates
  `AppLocalizations`.
- **Key names** follow `<screen><Thing>` (`b4SearchHint`); shared words use `common*`. Every French key has an
  `@description`, and a lint test checks **FR / AR key parity**.
- **No hard-coded text** in widgets (lint test).
- **RTL:**
  - layout relies on `Directionality` with `EdgeInsetsDirectional`, `AlignmentDirectional` and `start` / `end`;
    a lint test refuses `left` / `right`;
  - directional icons use Lucide's `…Dir` variants, so they mirror;
  - phone, e-mail and password boxes stay LTR;
  - the wordmark is always Latin and LTR.
- **Numbers:** Western digits in both languages; currency « DA » / « دج ».
- **Arabic copy:** Modern Standard Arabic, written for the app, with a glossary (Job → وظيفة, Mission → مهمة,
  Événement → فعالية, Bénévolat → تطوع, Postuler → قدّم طلبك, Non rémunéré → غير مدفوع).
- **Push texts** follow the language saved with the phone's token.

---

## 15. Design system and the mascot

- **Tokens only** (`core/theme/`):
  - `AppColors` / `context.colors`: a light and a dark palette (background `#FAF8F2` / `#0E1412`, soot primary
    button that becomes sage in dark mode, moss, eucalyptus match pill, mist blue, danger `#B5533C` / salmon in
    dark);
  - `Space`, `Radii` (card 23, field 18, button 16), `Sizes`, `context.type` (the type scale).
  - A lint test refuses raw colours and `TextStyle(` in `lib/features`.
- **Fonts:** Manrope (variable) through `appText(size:, weight:, wght:)`, which sets both `fontWeight` and the
  `wght` axis. IBM Plex Sans Arabic is the fallback for Arabic.
- **Shared widgets** (`core/widgets/`, about 55): `AppButton`, `AppTextField`, `PasswordField`, `CodeInput`,
  `PickerSheet`, `SelectChip`, `SegmentedControl`, `UnderlineTabs`, `BottomNav` (with badge), `StatusBanner`,
  `StateView`, `Skeleton`, `SuccessPage`, `ConfirmSheet`, …
- **Bottom sheets:** every one goes through `showAppSheet`, which keeps the content above the navigation bar and
  the keyboard.
- **Jobby, the mascot** (`features/mascot/`): a briefcase character with glasses, a bow tie and a notepad,
  ported from a React canvas prototype.
  - `JobbySim` (a `ChangeNotifier`) simulates the bob, squash and stretch, blinks, writing and sleeping, and a
    hop on tap.
  - `JobbyPainter` draws it in a 0–100 box.
  - Under reduced motion it stays still.

---

## 16. Testing

**715 Flutter tests** plus **9 Edge Function tests**, all green on Linux on 2026-12-12, goldens included.
`flutter analyze` is clean.

| Kind | Where | What it checks |
|---|---|---|
| **Widget + golden** | `test/screens/*_test.dart` (22 files), `test/screens/goldens/` | Every screen in **4 variants** (FR / AR × light / dark) at the mockup's size, compared pixel by pixel; interaction tests (taps, typing, navigation) |
| **Robustness** | `robustnessTests` in `test/helpers.dart` | Each screen at 320×640, at text ×1.3, in FR and AR: no overflow |
| **Unit** | `test/unit/` (27 files) | Cubits / Bloc, match score, contact guard, credentials, phone, formatters, text direction, SQLite cache (through FFI), fake backend rules, fake store, session switching, CV content and PDF, push controller, error mapping, Supabase auth errors, Android manifest |
| **End to end** | `test/app_flow_test.dart` | The real app on the fake backend: sign-up → role → profile → feed → apply → employer accepts → contact revealed… |
| **Lint** | `test/lint/` | No raw colours, no `TextStyle(`, no left / right, no hard-coded strings in features; FR / AR ARB parity and descriptions |
| **Database** | `supabase/tests/rules.sql` | Business rules on the real schema as different users, rolled back; Dart / SQL parity vectors |
| **Edge Function** | `supabase/functions/push/push_test.ts` | Texts in both languages, the FCM message format, dead-token detection, the secret check, JWT signing for Google OAuth, sending |

**Notes:**

- Goldens are rendered on **Linux**. On macOS, font rendering differs by 1–3 % of pixels, so goldens are never
  updated from a Mac.
- Screens with the animated mascot can't use `pumpAndSettle`; tests pump fixed durations instead.
- Golden comparison against the mockups: `tool/mockup_compare.py`.

---

## 17. Build, tooling and budgets

```bash
flutter pub get
flutter analyze && flutter test
flutter run --dart-define-from-file=env/dev.json     # real backend; without it: fake data
flutter gen-l10n                                      # after editing .arb files
node --test supabase/functions/push/push_test.ts
python3 -I tool/firebase_android_values.py            # google-services.json → firebase.xml
```

- **Secrets** come only from `--dart-define` (Supabase URL + **publishable** key). `env/dev.json`,
  `google-services.json` and `firebase.xml` are gitignored. The `service_role` key, SMTP password and FCM
  service account live only in dashboards.
- **Feature flags:** `lib/core/config/features.dart` (`googleLogin`, `facebookLogin`).
- **Budgets:**
  - installed size < 40 MB; the release APKs measure 25.3 / 27.1 / 28.7 MB (armeabi-v7a / arm64 / x86_64);
  - must run on a **2 GB RAM Android 10** phone on 3G (tested on an AVD);
  - the feed and applications must open offline (SQLite).
- **Tools** (`tool/`): `mockup_compare.py` (golden against mockup, band by band), `render_brand_test.dart`
  (logo PNGs for the launcher icon and native splash), `run_linux.sh` (phone-sized desktop preview).

---

## 18. Security and privacy summary

| Concern | How it is handled |
|---|---|
| Who can read what | RLS on every table, column-level grants, `anon` has no access, definer helpers in a non-exposed schema |
| Phone numbers | Readable only by the owner or the accepted counterpart; returned only by `application_contact` |
| Contact details in free text | `safe_text` domain in SQL + `ContactGuard` in Dart |
| Student location | Commune level only, never an exact position, never shown to employers (C8 shows the commune name, not km) |
| Abuse limits | 3 open posts (advisory lock), 5 support messages a day, 3 code tries, resend after 60 s |
| CV | The drawn CV is generated on the phone: no CV data is sent to build it. Its phone-only parts stay in prefs. The uploaded PDF sits in a private bucket, readable only by employers it was sent to |
| Account deletion | `delete_my_account()` deletes the auth user; everything cascades (Law 18-07 / ANPDP) |
| Shared phones | Sign-out clears account prefs, the SQLite cache and CV extras, and unregisters the push token; `sessionAccountProvider` rebuilds every repository for a new account |
| Pushes | No personal data: only the kind and the post title. The Edge Function is protected by a shared secret, and dead tokens are removed |
| Secrets | Never in the repo; dashboards and gitignored files only |

---

## 19. What is not built yet

The remaining Must features:

- **F3:** exam / holiday exceptions to the availability grid.
- **F5:** B5 filters, and more than 50 posts per page.
- **F8:** shift completion, no-shows (2 → 30-day suspension), work history (C10, B12).
- **F10:** D1 notification list (the `notifications` table already exists) and local reminders before an accepted
  shift (timing still to decide: 2 h before, or the day before + 2 h).
- **F11:** D4 report / block (3 reports from different users hide an item).
- **F12:** C2 employer verification (`verified` is set by the team for now).

**Known issues:**

- **Sign-up codes:** these depend on the Gmail SMTP app password, which is currently refused (`535`, see
  `CLAUDE.md` §0).
- **Google sign-in:** hidden while its deep-link return is fixed.
- **Posts after their date:** a one-day post stays open until midnight after its shift, and an employer can
  accept someone on a past post. Both will be fixed with F8.
