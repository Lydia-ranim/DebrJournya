# DebrJournya — Technical overview

*« Le job qui s'adapte à ton emploi du temps »*

This document explains what the app does, how each feature is built, which technologies it uses, how the
database is designed and protected, and where the Bloc / Cubit classes are used and why. It describes the code
on the branch `firebase` as of **13 December 2026**, after the move from Supabase to Firebase (CLAUDE.md §9,
« Firebase only »). For day-to-day working rules and the decisions log, see `CLAUDE.md`. For
the product spec, see `Docs/spec/DebrJournya_spec.md`.

---

## Contents

1. [The product in one page](#1-the-product-in-one-page)
2. [Technology stack](#2-technology-stack)
3. [Repository layout](#3-repository-layout)
   - [3.1 File by file](#31-file-by-file)
4. [Architecture](#4-architecture)
5. [Start-up, navigation and the two shells](#5-start-up-navigation-and-the-two-shells)
6. [State management: Riverpod and Bloc / Cubit](#6-state-management-riverpod-and-bloc--cubit)
7. [Data layer: repositories, Firebase and the fake backend](#7-data-layer-repositories-firebase-and-the-fake-backend)
8. [The server (Firebase: Firestore and Cloud Functions)](#8-the-server-firebase-firestore-and-cloud-functions)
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
| Per-screen logic | `flutter_bloc` | ^9.1.2 | `Cubit`s for forms and a `Bloc` for the « Vérifie ta boîte mail » screen (§6) |
| Backend client | `firebase_auth` + `cloud_functions` | ^7.1.0 / ^7.1.0 | Sign-in, the e-mailed links, and every server call (callable functions; the app never reads Firestore itself) |
| Local database | `sqflite` + `path` | ^2.4.6 / ^1.9.1 | Offline copies of the feed, « Mes candidatures » and the student's profile |
| Device settings | `shared_preferences` | ^2.5.6 | Language, onboarding seen, cached role, CV settings, draft profile |
| Push | `firebase_core` + `firebase_messaging` | ^5.2.0 / ^17.1.0 | FCM tokens and incoming pushes. Configured from string resources, without the Gradle plugin |
| PDF | `pdf` | ^3.13.1 | Builds the CV PDF **on the phone** |
| Sharing | `share_plus` | ^13.3.1 | The system share sheet for the CV |
| File picking | `file_picker` | ^13.6.1 | Picks the student's own PDF (« CV importé ») |
| Links | `url_launcher` | ^6.3.3 | WhatsApp, phone call, mail (D3, D5) |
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
| Hosting | **Firebase**, project `debrjournya-586af` (Blaze plan), region **europe-west1** |
| Database | **Cloud Firestore**: the collections keep the former table names and column names. `firestore.rules` refuses every client |
| Auth | **Firebase Auth**: e-mail and password; the address is confirmed by a **link Firebase e-mails** (no SMTP to run). Google / Facebook not built on Firebase (hidden) |
| API | **Cloud Functions** (v2, TypeScript, Node 22, `functions/`): one callable per former RPC or guarded write. They are the only way in, and they hold every business rule |
| Files | Cloud Storage: `cvs/<uid>/cv.pdf` (PDF only, 5 MB max), read and written through the functions only (`storage.rules` refuses clients) |
| Push delivery | **Firebase Cloud Messaging**, sent by the `sendPush` function (Admin SDK, the project's own service account: no key to keep) |

Until 13 December 2026 the backend was Supabase (Postgres, RLS, SQL triggers, an Edge Function). The SQL is in
the git history (`supabase/`); its rules were ported one by one, with the same names, to `functions/`.

---

## 3. Repository layout

```
/                          Flutter project root (package debrjournya)
├─ lib/
│  ├─ main.dart            starts the app: prefs, geo data, SQLite cache, Firebase → ProviderScope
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
│  │  ├─ firebase/         backend_config.dart (Firebase or the fakes), api.dart (callable functions)
│  │  ├─ text/             contact_guard.dart, formatters, digits, text direction, accent folding
│  │  ├─ theme/            app_colors.dart, app_theme.dart, tokens.dart
│  │  └─ widgets/          ~55 shared widgets (buttons, fields, cards, sheets, nav bar, states…)
│  └─ features/
│     ├─ splash/ language/ onboarding/ mascot/       A1, A3, A2, Jobby
│     ├─ auth/       data/ domain/ logic/ widgets/   sign-in, sign-up, A5 e-mail link, forgot password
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
├─ functions/             the server: Cloud Functions in TypeScript (src/api, src/lib, src/push),
│                          tests on the emulators (test/), seed and cleanup scripts (scripts/)
├─ firebase.json, firestore.rules, firestore.indexes.json, storage.rules, .firebaserc
├─ test/                   widget, golden, unit, lint and end-to-end tests (§16)
├─ tool/                   mockup comparison, logo rendering, Firebase config, Linux runner
├─ assets/                 fonts, brand PNGs, data/communes.json
├─ android/                applicationId com.debrjournya.debrjournya
└─ Docs/                   spec, designs (52 screens × light/dark), setup guides, this file
```

The app holds about **28,000 lines of Dart** in `lib/` (not counting generated localisation) and about
**10,600 lines** of tests.

### 3.1 File by file

What each file holds, folder by folder. Line counts are rounded and show size only (13 Dec 2026). Generated
files (`app_localizations*.dart`, the Android launcher / splash images) are mentioned but not detailed.

#### Root

| File | Contains |
|---|---|
| `pubspec.yaml` / `pubspec.lock` | Package name, Dart / Flutter versions, every dependency (§2), assets and fonts, the launcher-icon and native-splash settings |
| `analysis_options.yaml` | Lint rules for `flutter analyze` |
| `l10n.yaml` | Tells `flutter gen-l10n` to read `lib/core/l10n/`, French as template, class `AppLocalizations` |
| `env/dev.example.json` | Template for optional dart-defines (`USE_EMULATORS`, `EMULATOR_HOST`); real files are gitignored |
| `firebase.json`, `.firebaserc` | Firebase CLI config: the functions folder and runtime, rules files, emulator ports, the project id |
| `firestore.rules`, `storage.rules` | Deny every client: only the functions (Admin SDK) read and write |
| `firestore.indexes.json` | The composite indexes the functions' queries need |
| `CLAUDE.md` | Working rules, product rules, decisions log, open questions |
| `README.md` | Short public presentation, getting started, team |
| `.claude/skills/`, `.agents/skills/`, `skills-lock.json` | Claude Code skills (Dart, Flutter, Postgres best practices from the Supabase days) and their pinned versions |
| `android/` | Android project: `app/build.gradle.kts` (applicationId, signing), `AndroidManifest.xml` (permissions; no deep link since the move to Firebase links), `MainActivity.kt`, `res/` (launcher icon, splash, notification icon — generated; `values/firebase.xml` made from `google-services.json`, gitignored) |
| `linux/`, `web/` | Desktop / web runners made by Flutter; Linux is only used for the preview window and goldens |

#### `lib/` — entry points

| File | Contains |
|---|---|
| `main.dart` | `main()`: edge-to-edge bars, loads SharedPreferences, the wilayas / communes, opens the SQLite cache, registers the communes licence, starts Firebase (`BackendConfig.start()`, if the build has its config) and push, then `runApp` inside a `ProviderScope` with those overrides |
| `app.dart` | `DebrJournyaApp`: `MaterialApp.router` with the router, light / dark themes, the saved locale and the localisation delegates |

#### `lib/core/backend/` — shared data plumbing

| File | Contains |
|---|---|
| `errors.dart` | Typed exceptions (`NoConnectionException`, `ServerException`, one per rule refusal: `PostLimitException`, `ContactInfoException`…) and `mapDbError`, which turns Firebase errors (callable functions, Auth) into them (§7.2) |
| `fake_backend.dart` | `FakeBackend`: the in-memory database used by every fake repository, applying the same rules as the functions (§7.3) |
| `fake_seed.dart` | Sample data for the fakes: Batna accounts, businesses, posts, applications, plus `FakeNation` (other wilayas) |
| `fake_store.dart` | `FakeStore`: saves the fakes' accounts, session, roles and profiles in prefs (`fake.*`) for the preview |
| `session.dart` | Id of the signed-in user, for the fake repositories |
| `clock.dart` | The current time as a provider, fixed in tests and goldens |
| `rows.dart` | Helpers to read / write JSON rows (also used by the offline cache) |

#### `lib/core/` — other shared code

| File | Contains |
|---|---|
| `catalog/catalog.dart` | Reference lists stored by key and shown in the reader's language: skills, universities, fields of study, activities, languages… |
| `config/features.dart` | Feature flags (`googleLogin`, `facebookLogin` = false) |
| `config/app_info.dart` | Version name shown in D2 |
| `geo/geo.dart` | `Wilaya`, `Commune`, loading `assets/data/communes.json`, distance between communes |
| `l10n/app_fr.arb`, `app_ar.arb` | Every user-facing text in French (template, with `@key` descriptions and the Arabic glossary) and Arabic |
| `l10n/app_localizations*.dart` | Generated by `flutter gen-l10n` — never edit by hand |
| `l10n/locale_provider.dart` | The chosen language, saved in prefs; phone language as the default |
| `matching/match.dart` | Dart side of the match score: availability, skills, distance fits (§11) |
| `matching/schedule.dart` | When a post happens: one date / range or weekly days + hours |
| `matching/week_grid.dart` | The 7 × 4 availability grid (days × moments) |
| `platform/launcher.dart` | Opens WhatsApp / the dialer through `url_launcher`, behind an interface for tests |
| `push/push_service.dart` | Firebase Messaging behind an interface: permission, token, pushes received / tapped |
| `router/app_router.dart` | `Routes` (every path) and `routerProvider` (go_router): redirects by session, role and setup, both shells, every screen (§5) |
| `storage/cache.dart` | `ListCache` / `SqliteListCache` (`debrjournya.db`) and `MemoryListCache` for tests (§9.1) |
| `storage/preferences.dart` | `sharedPreferencesProvider` and `PrefKeys`, the names of every saved setting (§9.2) |
| `firebase/backend_config.dart` | `BackendConfig.start()`: Firebase if the build has its config (or the emulators), else the fakes; `isConfigured` |
| `firebase/api.dart` | `Api`: calls a Cloud Function (region `europe-west1`) and returns plain rows; errors through `mapDbError` |
| `text/contact_guard.dart` | Spots phone numbers, e-mails, links and @handles in free text (F7, mirrored in `functions/src/lib/text.ts`) |
| `text/formatters.dart` | `Fmt`: amounts (« 1 500 DA »), dates, schedules, phones, distances, free moments, in both languages |
| `text/digits_formatter.dart` | Input formatter: digits only, grouped by thousands |
| `text/direction.dart` | Text direction of something a person wrote (bio, message) |
| `text/fold.dart` | Lower-case + accent folding for search |
| `theme/app_colors.dart` | `Palette` (measured colours) and `AppColors` light / dark, read with `context.colors` |
| `theme/app_theme.dart` | `AppTheme` (Material themes built from the tokens), `AppFonts`, `appText()` |
| `theme/tokens.dart` | `Space`, `Radii`, `Sizes` and `AppTypography` (`context.type`) |

#### `lib/core/widgets/` — the shared UI kit (≈ 50 files)

| Group | Files |
|---|---|
| Buttons | `app_button.dart` (primary / secondary / danger), `text_action.dart`, `round_icon_button.dart`, `dashed_button.dart`, `social_button.dart` |
| Form fields | `field_frame.dart` (label + box + error), `app_text_field.dart`, `password_field.dart`, `text_area.dart` (with counter), `select_field.dart`, `search_field.dart`, `counter_box.dart`, `code_input.dart` (A5 boxes), `app_checkbox.dart`, `field_tap_area.dart`, `drop_focus.dart` |
| Choices | `choice_card.dart`, `option_card.dart`, `select_chip.dart`, `segmented_control.dart`, `underline_tabs.dart`, `picker_sheet.dart` (searchable list in a sheet) |
| Page frames | `form_page.dart`, `top_bar.dart`, `page_header.dart`, `brand_header.dart`, `bottom_action_bar.dart`, `bottom_nav.dart` (`AppNavBar`), `step_progress.dart`, `page_dots.dart`, `system_bars.dart` |
| Cards and blocks | `app_card.dart`, `icon_tile.dart`, `initials_tile.dart`, `labels.dart`, `settings_group.dart`, `info_box.dart`, `notice_box.dart`, `linked_text.dart`, `or_divider.dart`, `wordmark.dart` |
| Sheets | `app_sheet.dart` (`showAppSheet`, kept above nav bar / keyboard), `confirm_sheet.dart` |
| States | `state_view.dart` (empty / error / offline), `load_failure.dart`, `skeleton.dart`, `loading_dots.dart`, `success_page.dart`, `status_banner.dart`, `page_notice.dart`, `coming_soon_screen.dart` |

#### `lib/features/` — one folder per feature

Each feature follows the same split: screens at the top of the folder, `data/` (repository interface +
Firebase and fake implementations, providers), `domain/` (plain models), `logic/` (Cubits / Blocs),
`widgets/` (pieces used only by that feature).

| Folder | Files and what they hold |
|---|---|
| `splash/` | `splash_screen.dart` — A1: animated Jobby, wordmark, tagline, loader, waits for start-up |
| `language/` | `language_screen.dart` — A3: French / Arabic cards, each in its own language |
| `onboarding/` | `onboarding_screen.dart` — A2's three slides; `onboarding_art.dart` — their drawn illustrations |
| `mascot/` | `jobby.dart` (widget), `jobby_painter.dart` (drawing), `jobby_sim.dart` (motion: bob, blink, hop) (§15) |
| `auth/` | Screens: `sign_in_screen.dart`, `sign_up_screen.dart`, `email_link_screen.dart` (A5 « Vérifie ta boîte mail »), `forgot_password_screen.dart`. `data/`: `auth_repository.dart` (interface, errors, fake), `firebase_auth_repository.dart`, `profile_repository.dart` (role, phone). `domain/`: `credentials.dart` (e-mail / password checks), `phone_number.dart` (Algerian mobile rules). `logic/`: `auth_form_cubit.dart` (shared base), `auth_cubits.dart` (one Cubit per form), `email_link_bloc.dart`. `widgets/`: `auth_layout.dart`, `auth_form_view.dart`, `social_buttons.dart`, `link_notice.dart` |
| `role/` | `role_screen.dart` — A6: student or employer, once |
| `student/` | `profile_screen.dart` (B1), `skills_screen.dart` (B2), `preferences_screen.dart` (B3), `availability_screen.dart` (weekly grid), `student_draft.dart` (B1–B3 draft saved as typed). `data/student_repository.dart`, `domain/student_profile.dart` |
| `employer/` | `company_screen.dart` (C1). `data/employer_repository.dart`, `domain/employer_profile.dart` |
| `posts/` | `student/`: `feed_screen.dart` (B4), `post_card.dart`, `post_details_screen.dart` (B7 / B8). `employer/`: `my_posts_screen.dart` (C4), `new_post_screen.dart` (C3 create / edit), `post_preview_screen.dart` (C3 Aperçu), `post_published_screen.dart` (success), `post_admin_screen.dart` (C5), `suggestions_screen.dart` (C8). `data/`: `post_repository.dart`, `suggestion_repository.dart`. `domain/`: `post.dart`, `suggestion.dart`. `widgets/post_labels.dart` (pay, « Non rémunéré ») |
| `applications/` | `student/`: `apply_screen.dart` (B9), `applied_screen.dart` (sent), `my_applications_screen.dart` (B10 + invitations). `employer/`: `applicants_screen.dart` (C6), `applicant_screen.dart` (C7). `contact_screen.dart` (D3). `data/`: `application_repository.dart`, `decision_alerts.dart` (count on « Candidatures »). `domain/application.dart` (statuses). `widgets/application_widgets.dart` |
| `cv/` | `cv_screen.dart` (E1), `cv_edit_screen.dart` (E3), `cv_export_screen.dart` (E4), `cv_widgets.dart` (sections and their editors), `cv_pdf.dart` (PDF layout), `cv_file_card.dart` (« CV importé »), `applicant_cv_screen.dart` (the CV an employer sees). `data/`: `cv_providers.dart`, `cv_store.dart` (phone-only extras), `cv_file_repository.dart` (Storage `cvs/`, through the functions), `cv_pdf_maker.dart`, `file_sharer.dart`. `domain/cv.dart` |
| `notifications/` | `push_controller.dart` (token in step with the user), `push_scope.dart` (around both shells: banners, taps, reload on resume). `data/device_token_repository.dart` |
| `settings/` | `settings_screen.dart` (D2, also the « Profil » / « Entreprise » tabs), `change_email_screen.dart`, `change_password_screen.dart`. `data/account_repository.dart` (sign-out, delete account) |
| `help/` | `help_screen.dart` (D5: help, privacy, terms tabs). `data/support_repository.dart`, `logic/contact_cubit.dart` (« Nous écrire ») |
| `shell/` | `student_shell.dart`, `employer_shell.dart` (bottom nav), `brand_frame.dart` (logo row above tabs), `soon_tab.dart` (« Bientôt ») |

#### `functions/` — the server (Cloud Functions, TypeScript)

| File | Contains |
|---|---|
| `package.json`, `tsconfig.json` | Node 22, `firebase-functions` v7, `firebase-admin`; scripts `build`, `test` (emulators), `serve`, `seed`, `cleanup`, `deploy` |
| `scripts/copy_geo.mjs` | Copies `assets/data/communes.json` into `functions/data/` at build (distances without PostGIS) |
| `src/index.ts` | Exposes every callable through one wrapper (auth + confirmed e-mail, errors), region `europe-west1`, and the `sendPush` trigger |
| `src/lib/auth.ts` | `uidOf`: signed in **and** e-mail confirmed, or refused |
| `src/lib/db.ts` | Firestore handle, collection names (the former tables), `rule()` / `invalid()` errors carrying the SQL rule names, row helpers |
| `src/lib/validate.ts` | The former CHECK constraints, with their names: lengths, lists, phone, no contact details (`safe_text`) |
| `src/lib/match.ts`, `geo.ts`, `time.ts`, `text.ts`, `posts.ts` | Match score, distances between communes, Algiers dates, accent folding and the contact-detail guard, « is this post still live » |
| `src/api/profile.ts` | Profiles, role once, locale, student / employer profiles (former `handle_new_user`, guards) |
| `src/api/posts.ts` | Feed (« Pour toi » / « Tout », search, details), the employer's posts, create (3-post limit), edit (`guard_post_update`), close, students available nearby |
| `src/api/applications.ts` | Apply, B10 list, applicants sorted by match, viewed / accepted / declined (places, « Pourvue »), the contact once accepted |
| `src/api/suggestions.ts`, `cv.ts`, `support.ts`, `devices.ts`, `account.ts` | C8 suggestions and invitations; the CV PDF; D5 messages (5 a day); push tokens; account deletion |
| `src/push/messages.ts`, `send.ts` | The three push texts in FR / AR; sending with FCM and dropping dead tokens |
| `test/rules.test.ts` | The former `rules.sql` cases (same numbers) against the Firestore / Auth / Storage emulators |
| `test/rules_client.test.ts` | A signed-in client can't read or write Firestore or Storage directly |
| `test/unit/` | Match, text guard and push messages |
| `scripts/seed.ts`, `seed_data.ts`, `cleanup.ts` | Demo and QA data (same ids as the former SQL seeds; QA password from the environment only), and its removal |

#### `test/`

| File / folder | Contains |
|---|---|
| `helpers.dart` | Font loading (`loadAppFonts`), the test `harness`, `goldenFrame`, `screenGoldens` (4 variants), `robustnessTests`, `resetPrefs` |
| `app_flow_test.dart` | The real app driven end to end on the fake backend (sign-up → setup → apply → accept…) |
| `widget_test.dart` | Splash and Jobby basics |
| `fake_push.dart` | A fake push service the tests control |
| `screens/*_test.dart` (22) + `screens/goldens/` | One file per screen or flow: goldens (FR / AR × light / dark), robustness, interactions |
| `unit/*_test.dart` | Cubits / Blocs, fake backend rules, cache, matching, formatters, phone, contact guard, push, Firebase Auth and error mapping… |
| `widgets/*_test.dart` (7) | Shared widgets (button, sheet, tabs, segmented control, system bars…) |
| `lint/code_rules_test.dart` | No raw colours, no left / right, no `TextStyle(` or hard-coded text in features |
| `lint/arb_parity_test.dart` | Same keys and placeholders in French and Arabic, every key described |
| `goldens/` | A1 splash and Jobby goldens |

#### `tool/`, `assets/`, `Docs/`

| File / folder | Contains |
|---|---|
| `tool/mockup_compare.py` | Compares a golden with its mockup band by band |
| `tool/render_brand_test.dart` | Renders the Jobby logo PNGs for the launcher icon and splash |
| `tool/firebase_android_values.py` | `google-services.json` → `res/values/firebase.xml` |
| `tool/geo/build_communes.py` | Builds `communes.json` (used by the app and the functions) |
| `tool/run_linux.sh` | Phone-sized Linux preview window |
| `assets/fonts/` | Manrope (variable), IBM Plex Sans Arabic 500 / 700, licences |
| `assets/brand/` | Logo PNGs (launcher / splash input, social images) — not bundled |
| `assets/data/communes.json` | The 58 wilayas and their communes (FR / AR names, coordinates) + licence |
| `Docs/spec/DebrJournya_spec.md` | Product spec and business plan |
| `Docs/design/light/`, `dark/` | The 52 mockups in each theme; `mascot/` the Jobby prototype |
| `Docs/setup/firebase.md` | Console steps, emulators, deploy, seed, checks on phones |
| `Docs/superpowers/` | Wave-1 design and plan |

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
│               • Firebase…Repository   (real backend)                  │
│               • Fake…Repository       (on the shared FakeBackend)     │
│             + ListCache (SQLite) + SharedPreferences                  │
├──────────────────────────────────────────────────────────────────────┤
│ Server      Firebase: Cloud Functions (every rule) over Firestore,    │
│             Auth (e-mailed links), Storage, FCM                       │
└──────────────────────────────────────────────────────────────────────┘
```

### Principles

- **The server is the source of truth.** Every business rule is enforced in the Cloud Functions, the only way
  to Firestore (its security rules refuse every client). The app checks the same rules too, for a fast and
  friendly message, but never relies on its own check alone. Every rule also has a case in
  `functions/test/rules.test.ts`.
- **Feature-first folders.** Each feature owns its `data/`, `domain/`, `logic/` and screens.
- **Two backends behind one interface.** The app runs fully on fake data when the build has no Firebase config
  (`res/values/firebase.xml`) or with `--dart-define=FAKE_BACKEND=true`. This is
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
6. `BackendConfig.start()` (`core/firebase/backend_config.dart`): `Firebase.initializeApp()` when the build has
   its config (Firebase Auth restores the saved session), pointed at the local emulators with
   `--dart-define=USE_EMULATORS=true`. Without the config, every repository uses the fakes.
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
| `authRepositoryProvider`, `profileRepositoryProvider`, `studentRepositoryProvider`, `employerRepositoryProvider`, `postRepositoryProvider`, `applicationRepositoryProvider`, `suggestionRepositoryProvider`, `cvFileRepositoryProvider`, `supportRepositoryProvider`, `accountRepositoryProvider`, `deviceTokenRepositoryProvider` | `Provider` | Return the Firebase implementation if `BackendConfig.isConfigured`, otherwise the fake one |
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
five concrete auth forms, plus the D5 contact form) and **one Bloc**.

#### Summary

| Class | Type | File | Screen(s) | State |
|---|---|---|---|---|
| `AuthFormCubit` | **abstract `Cubit<AuthFormState>`** | `auth/logic/auth_form_cubit.dart` | base of the five below | `AuthFormState` |
| `SignInCubit` | `Cubit` (extends `AuthFormCubit`) | `auth/logic/auth_cubits.dart` | A4 Connexion | `AuthFormState` |
| `SignUpCubit` | `Cubit` | same | Inscription | `AuthFormState` |
| `ForgotPasswordCubit` | `Cubit` | same | Mot de passe oublié | `AuthFormState` |
| `ChangeEmailCubit` | `Cubit` | same | D2 › Changer d’e-mail | `AuthFormState` |
| `ChangePasswordCubit` | `Cubit` | same | D2 › Changer le mot de passe | `AuthFormState` |
| `EmailLinkBloc` | **`Bloc<EmailLinkEvent, EmailLinkState>`** (event-driven) | `auth/logic/email_link_bloc.dart` | A5 « Vérifie ta boîte mail » (sign-up, recovery, e-mail change) | `EmailLinkState` |
| `ContactCubit` | `Cubit<ContactState>` | `help/logic/contact_cubit.dart` | D5 « Nous écrire » | `ContactState` |

**Why a Cubit for forms and a Bloc for A5:**

- A form is "call a method, get a new state". This is a Cubit: `submit(email, password)`.
- A5 has **several independent triggers** that race each other:
  - « J’ai confirmé mon adresse »;
  - the app coming back to the foreground (the user opened the link in the mail app), which checks quietly;
  - « Renvoyer l’e-mail »;
  - a **one-second timer** counting down to the resend.

  Modelling them as events (`LinkCheckRequested(quiet)`, `LinkResendRequested` and the private `_Ticked`)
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
  Future<void> social(SocialProvider p) { … }                    // Google / Facebook (not built on Firebase)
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
- `codeSentTo`: the address a link was sent to, so the screen opens A5 (the name is from the code days);
- `done`: the change was made.

`copyWith` uses a `_keep` sentinel so that a field can be set back to `null`.

Each concrete Cubit only adds its `submit` method:

1. Validate locally (`Credentials.isEmail`, `isStrongEnough`).
2. Call the repository inside `submitting`.
3. Translate its own exceptions through `known:`. For example, `InvalidCredentialsException` becomes
   `passwordError: wrongCredentials`, and `EmailTakenException` becomes `emailError: emailTaken`.

Two special cases:

- **`SignInCubit`:** when the address was never confirmed, it sends a new link and sets `codeSentTo`.
- **`SignUpCubit`:** the account is made and the confirmation link sent: no user yet, so it sets `codeSentTo`.

#### `EmailLinkBloc` — A5 « Vérifie ta boîte mail »

- **State (`EmailLinkState`):** `left` (time until a resend is allowed), `problem` (`notYet` / `tooMany` /
  `failed`), `busy`, `offline` (a counter, as in the forms), `confirmed`.
- **Rules:**
  - A check reloads the account (`AuthRepository.checkConfirmed`): confirmed → signed in, with a fresh token so
    the functions see `email_verified`; not yet → « Ton adresse n’est pas encore confirmée » (not shown for a
    quiet check).
  - A resend is allowed after 60 s (`resendAfter`) and restarts the countdown.
- The timer is a `Timer.periodic` that adds `_Ticked` events. It is cancelled when the countdown ends and in
  `close()`.
- The constructor takes the `CodePurpose` (`signUp`, `recovery`, `emailChange`). Only sign-up checks the account;
  for a recovery or a new address the screen only says where the link went and offers « Renvoyer » / « Terminé »
  (the new password is chosen on Firebase's page; the new address applies when its link is opened).

#### `ContactCubit` — D5 « Nous écrire »

- **State:** `subject` (a `SupportSubject`), `problem` (`tooShort` / `tooMany` / `unexpected`), `busy`, and two
  counters: `offline`, and `sent`, which tells the screen to clear the box and say the message was sent.
- **Checks:** at least 10 characters, at most 2000. The **5 messages a day** limit comes from the server
  (`TooManyMessagesException`, raised by the `sendSupport` function).

#### How a screen uses them (the pattern repeated everywhere)

```dart
class _SignInScreenState extends ConsumerState<SignInScreen> with AuthFormEffects {
  late final _cubit = SignInCubit(ref.read(authRepositoryProvider)); // repository from Riverpod

  @override
  void dispose() { _cubit.close(); super.dispose(); }

  @override
  Widget build(BuildContext context) => BlocConsumer<SignInCubit, AuthFormState>(
    bloc: _cubit,
    listener: authFormChanged,   // one-off effects: unfocus, offline banner, open A5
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

## 7. Data layer: repositories, Firebase and the fake backend

### 7.1 Repositories

Each feature defines an **abstract repository**, a **Firebase implementation** and a **fake implementation**.
The Firebase ones call the Cloud Functions through `Api` (`core/firebase/api.dart`: `call`, `rows`, `row`, on
`FirebaseFunctions.instanceFor(region: 'europe-west1')`), which turns the answers into plain Dart maps; the
models read them with the same `fromRow` as before, because the functions return the former SQL rows.

| Repository | Main methods | Firebase calls |
|---|---|---|
| `AuthRepository` | `signIn`, `signUp`, `sendCode` (sends a link), `checkConfirmed`, `changeEmail`, `changePassword`, `signInWith`, `signOut`, `changes` stream | Firebase Auth (`signInWithEmailAndPassword`, `createUserWithEmailAndPassword` + `sendEmailVerification`, `reload`, `sendPasswordResetEmail`, `reauthenticateWithCredential`, `verifyBeforeUpdateEmail`, `updatePassword`) |
| `ProfileRepository` | `myRole`, `setRole` | `myProfile`, `setRole`, `setLocale` |
| `StudentRepository` | `mine`, `save` (B1–B3, D2, « Visible par les employeurs ») | `myStudentProfile`, `saveStudentProfile` |
| `EmployerRepository` | `mine`, `save` | `myEmployerProfile`, `saveEmployerProfile` |
| `PostRepository` | `feed(query)`, `details`, `myPosts`, `create`, `update`, `close`, `availableStudents` | `feed`, `employerPosts`, `createPost`, `updatePost`, `closePost`, `availableStudents` |
| `ApplicationRepository` | `apply(postId, message, {cvLanguage, cvFile})`, `mine`, `applicants`, `markViewed`, `decide`, `contact` | `apply`, `myApplications`, `postApplicants`, `markViewed`, `decide`, `applicationContact` |
| `SuggestionRepository` | `suggestions(postId)`, `invite`, `myInvitations` | `postSuggestions`, `invite`, `myInvitations` |
| `CvFileRepository` | `mine`, `upload`, `remove`, `download` | `myCvFileName`, `uploadCvFile` / `downloadCvFile` (the PDF as base64), `removeCvFile` |
| `SupportRepository` | `send(subject, message)` | `sendSupport` |
| `AccountRepository` | `deleteAccount` | `deleteMyAccount` |
| `DeviceTokenRepository` | `register(token, platform, locale)`, `unregister` | `registerDeviceToken`, `unregisterDeviceToken` |

### 7.2 Error mapping (`core/backend/errors.dart`)

Screens never see Firebase or socket errors. Every call goes through `mapDbError`, which turns them into the
app's own exceptions:

- **Network** (`SocketException`, `TimeoutException`, a function answering `unavailable` or `deadline-exceeded`,
  Firebase Auth's `network-request-failed`) → `NoConnectionException`.
- **Rules:** a function refuses with `HttpsError('failed-precondition' | 'invalid-argument', '<name>')`, the
  name being the former SQL one (`post_limit_reached`, `safe_text_no_contact`…). `ruleError` turns it into
  `PostLimitException`, `ContactInfoException`, `PostNotOpenException`, `PostFullException`,
  `AlreadyAppliedException`, `ProfileIncompleteException`, `PostInPastException`,
  `UnpaidNeedsVerificationException`, `PostHasAcceptedException`, `PlacesBelowAcceptedException`,
  `TooManyMessagesException`, `CvFileTooBigException`, `CvFileNotPdfException`.
- **Auth:** `FirebaseAuthRepository.authError` maps `invalid-credential` / `wrong-password`,
  `email-already-in-use`, `weak-password`, `too-many-requests`… to the auth exceptions.
- **Anything else** → `ServerException(detail)`.

### 7.3 The fake backend (`core/backend/fake_backend.dart`)

`FakeBackend` is an in-memory stand-in for the server. It **enforces the same rules and raises the same
exceptions** as the functions: the 3-post limit, contact blocking, status transitions, places, the 30 km
« Pour toi » filter, the match score, and so on. Every call takes the caller's user id, as the functions do.

- **Tests** use `testBackend()`: Batna sample data only, so the goldens never move.
- **The preview app** (no Firebase config) uses `FakeBackend.seeded(nationwide: true)`: about 25 employers and
  posts and about 20 students in 11 more wilayas (`FakeNation`).
- **`FakeStore`** saves accounts, session, roles, profiles and an uploaded CV (as base64) in prefs under
  `fake.*`, so the preview keeps you signed in between launches. `FakeAuthRepository` confirms an address at
  once in the preview (A5 says so) and lets tests open the link themselves (`openLink`).
- **Limits:** the fakes can hide server differences. That is why every rule also has a case in
  `functions/test/rules.test.ts`.

### 7.4 Switching accounts safely

`sessionAccountProvider` tracks the signed-in user id, and every repository provider `ref.watch`es it. When a
different account signs in, all repositories and the lists depending on them are rebuilt. At sign-out the app:

- clears every account-bound pref (`PrefKeys.account`);
- empties the SQLite cache;
- clears the CV extras;
- unregisters the push token.

The next person on the phone starts clean.

---

## 8. The server (Firebase: Firestore and Cloud Functions)

### 8.1 How it fits together

```
app ──callable──► Cloud Function (europe-west1) ──Admin SDK──► Firestore / Storage
                    │ checks: signed in, e-mail confirmed, the rules of CLAUDE.md §3
                    └─ writes notifications/{id} ──► sendPush (trigger) ──► FCM ──► phones
```

- **One way in.** `firestore.rules` and `storage.rules` deny every read and write from clients. The app only calls
  the functions (`functions/src/index.ts`), which run with the Admin SDK. So a rule written in a function can't
  be bypassed, which is what RLS, column grants and triggers did on Supabase.
- **Every callable** goes through one wrapper: no auth, or a password account whose e-mail isn't confirmed →
  `unauthenticated` / `permission-denied`; a rule refusal → `failed-precondition` with the rule's name; a bad
  value → `invalid-argument` with the former constraint name.
- **Server code is deployed from the repo only** (`npm run deploy` after `npm test`), like the former migrations.

### 8.2 Collections

Same names and fields as the former tables (doc id = the former row id). Timestamps are Firestore timestamps,
sent to the app as ISO strings.

#### `profiles` — one row per auth user

| Column | Type | Notes |
|---|---|---|
| doc id | the Firebase Auth uid | Created by the first `myProfile` call (former sign-up trigger) |
| `phone` | text | `+213[567]xxxxxxxx`, typed in B1 / C1. **Private until acceptance** |
| `role` | text | `student` / `employer`. **Set once** (`setRole`) |
| `locale` | text | `fr` / `ar` |
| `created_at`, `updated_at` | timestamp | |

#### `wilayas` and `communes` — reference data

- `wilayas(code, name_fr, name_ar, lat, lng)`.
- `communes(id, wilaya_code, lat, lng)`. Written by the seed for reference; the functions read the same data from
  their bundled copy of `assets/data/communes.json` to compute distances.
- **Students are only ever located at commune level.**

#### `student_profiles`

| Column | Constraint |
|---|---|
| `full_name` | no contact details, 2–60 characters |
| `university`, `field_of_study` | no contact details, 1–120 / 1–80 |
| `study_year` | `l1 l2 l3 m1 m2 phd other` |
| `commune_id` | a known commune (`student_profiles_commune_id_fkey`) |
| `languages` | ⊆ `{ar, fr, en, ber}` |
| `bio` | no contact details, ≤ 160 |
| `skills` | text[]: ≤ 10, ≤ 400 characters in total, no contact info |
| `work_types` | ⊆ `{part_time, full_time, contract}` |
| `availability` | **integer bitmask, 28 bits** (7 days × 4 slots, see §11), 0 … 268435455 |
| `onboarded` | bool: finished B1–B3 |
| `cv_file_name` | the uploaded PDF's name, or null |
| `visible_to_employers` | bool, default true (C8 suggestions) |

#### `employer_profiles`

- `name` (no contact details, 2–60).
- `activity` (`food`, `shop`, `association`, `events`, `individual`, `other`).
- `commune_id`.
- `address` (no contact details, 3–120, **exact**: employers' addresses are public).
- `description` (≤ 300).
- `verified`: set by the team until C2 exists.

#### `posts`

| Column | Notes |
|---|---|
| `employer_id` | the employer's uid |
| `kind` | `job` / `mission` / `event` |
| `title` | no contact details, 3–80 |
| `category` | `service`, `events`, `tutoring`, `sales`, `other` |
| `paid`, `pay_amount`, `pay_unit` | `posts_pay`: paid ⇒ amount and unit present; unpaid ⇒ both null. `posts_unpaid_events_only`: only events may be unpaid |
| `schedule` | `once` (with `date_start`, optional `date_end` ≤ 60 days later) or `recurring` (`days` bitmask, bit 0 = Monday) |
| `start_time`, `end_time` | different; `end < start` means past midnight |
| `commune_id`, `address` | exact place |
| `places` | 1–50 |
| `skills`, `languages` | as for students |
| `description` | no contact details, **optional**, ≤ 1000 |
| `status` | `open` / `filled` / `closed` (« Ouverte / Pourvue / Fermée ») |
| `accepted_count` | written by the functions only (`decide`, account deletion) |

The feed reads the open posts and filters them in the function (distance, slots, search): fine at beta size;
an index on `status` + `created_at` is the first step when it grows.

#### `applications`

| Column | Notes |
|---|---|
| doc id | `<post id>_<student id>`: **once per post and student** (`applications_once`) |
| `post_id`, `student_id`, `employer_id` | `employer_id` is copied from the post, so an employer's applicants are one query |
| `message` | no contact details, ≤ 300, optional |
| `status` | `sent → viewed → accepted / declined` |
| `match` | 0–100, **computed by the server** when the student applies (C6 sorts by it) |
| `cv_language` | `fr` / `ar` / null: the drawn CV joined, in that language |
| `cv_file` | bool: the uploaded PDF joined. Constraint `applications_cv_one`: never both |
| `created_at`, `viewed_at`, `decided_at` | set by the functions |

#### `invitations` (C8)

Doc id `<post id>_<student id>`; `post_id`, `student_id`, `created_at`.

#### `notifications`

`user_id`, `kind` (`application_received` / `application_accepted` / `application_declined`), `application_id`,
`post_id`, `post_title` (copied, so the push still reads well after an edit), `created_at`, `read_at`.

#### `device_tokens`

Doc id = the token; `user_id`, `platform` (`android` / `ios`), `locale`, `updated_at`. At most 5 per user (the
oldest go).

#### `support_messages` (D5)

`user_id`, `subject` (`application`, `post`, `account`, `bug`, `other`), `message` (10–2000 characters),
`created_at`. Users can never read them; the team reads them in the Firestore console.

### 8.3 Where the business rules live

| Former SQL | Now | Rule |
|---|---|---|
| `handle_new_user` | `ensureProfile` (first `myProfile`) | One `profiles` doc per account |
| `guard_profile_update`, `profiles_phone_format` | `setRole`, `validate.phone` | Role set once; phone `+213[567]…` |
| `check_new_post` (+ advisory lock) | `createPost` (transaction; it also writes the employer's profile, so two posts at once queue up) | Employer profile and phone required; **unpaid needs a verified employer**; no date in the past; **max 3 open, current posts** |
| `guard_post_update` | `updatePost`, `closePost` | No change on a closed post; **once someone is accepted, dates, hours and pay are locked**; places ≥ accepted; unpaid needs verification; status recomputed |
| `check_new_application`, `applications_check_cv_file` | `apply` (transaction) | Post open, current, not full; student onboarded with a phone; **match % computed and stored**; once only; the PDF must exist to be joined |
| `on_application_update` | `markViewed`, `decide` (transaction) | `sent→viewed/accepted/declined`, `viewed→accepted/declined`; `viewed_at` / `decided_at`; **accepting takes a place**, the last one marks the post `filled` |
| `applications_on_delete` | `deleteMyAccount` | An accepted student who leaves frees the place |
| `applications_notify_*` | inside `apply` / `decide` | Writes the `notifications` doc in the same transaction |
| `support_messages_check` | `sendSupport` | Max 5 messages per user per day |
| `safe_text` domain, CHECK constraints | `lib/validate.ts`, `lib/text.ts` | Lengths, lists, **no contact details** in free text |
| RLS select policies | the read functions | `feed` shows open posts, mine, or ones I applied to; `postApplicants` only to the post's owner, **never phone or e-mail**; `applicationContact` only when `accepted`; `downloadCvFile` only to the student or an employer who received it |

Refusals keep the SQL names (`post_limit_reached`, `post_full`, `invalid_transition`…); `mapDbError` turns them
into typed exceptions (§7.2).

### 8.4 The callables

| Function | Used by | Returns |
|---|---|---|
| `feed(p_kind, p_for_you, p_category, p_search, p_communes, p_id, p_limit, p_offset)` | B4, B7 / B8 | Open, current posts with employer name / verified, `distance_km`, `match`, `matching_cells`, `applied`. Search is accent-insensitive on title, description and employer name, or matching commune ids. **`p_for_you`: only posts with availability overlap > 0 and ≤ 30 km**, sorted by match; « Tout »: everything, newest first. Max 100 rows |
| `myApplications` | B10 | The student's applications with post and employer info |
| `employerPosts` | C4 / C5 | The employer's posts with `applicants` and `new_applicants` counts |
| `postApplicants(p_post)` | C6 / C7 / employer CV | Applicants (profile fields, **never phone or e-mail**), message, status, match, matching cells, `cv_language`, `cv_file` |
| `applicationContact(p_application)` | D3 | Name + phone of the other side, **only when `status = 'accepted'`** |
| `availableStudents(...)` | C3 preview | **A count only**: onboarded students within 10 km who are free on these slots |
| `postSuggestions(p_post)` | C8 | Up to 30 visible students ≤ 30 km, free on some slot, not applied: `short_name` (« Lina B. »), studies, commune, match, invited |
| `myInvitations` | B10 « Invitations » | Open posts the student was invited to and hasn't applied to |
| `registerDeviceToken`, `unregisterDeviceToken` | push | Upsert / delete this phone's token |
| `deleteMyAccount` | D2 | Deletes everything attached (applications, posts, invitations, notifications, tokens, messages, the CV file), then the Firebase Auth user (Law 18-07) |

Plus the writes: `setRole`, `setLocale`, `saveStudentProfile`, `saveEmployerProfile`, `createPost`, `updatePost`,
`closePost`, `apply`, `markViewed`, `decide`, `invite`, `uploadCvFile`, `removeCvFile`, `downloadCvFile`,
`myCvFileName`, `sendSupport`.

### 8.5 Storage

- **Path:** `cvs/<student id>/cv.pdf`, written by `uploadCvFile` (base64, **5 MB max, must start with `%PDF-`**).
- **Reading:** `downloadCvFile` returns it to the student, or to an employer while an application to one of
  their posts has `cv_file = true`. `storage.rules` deny every client.

### 8.6 Push (`sendPush`)

- A Firestore trigger on `notifications/{id}` (written by `apply` / `decide`): reads the user's `device_tokens`
  and sends one FCM message per phone, **in that phone's language** (`src/push/messages.ts`), with
  `sendEach`. **Tokens FCM reports as dead are deleted.**
- No secret to keep: the function uses the project's own service account.

### 8.7 Tests and seeds

- **`functions/test/rules.test.ts`** runs the former `rules.sql` cases (same numbers) against the Firestore /
  Auth / Storage emulators, calling the functions as different users: the 3-post limit, contact blocking,
  status transitions, visibility, places, the 30 km feed, CV access, invitations. `rules_client.test.ts` checks
  that a signed-in client can read or write nothing directly. `test/unit/` holds the **parity vectors** shared
  with the Dart unit tests (match score, contact guard), so Dart and TypeScript can't drift.
  `npm test` runs everything (120 tests on 2026-12-13).
- **`scripts/seed.ts`** (data in `seed_data.ts`): the wilayas and communes, demo employers and posts around
  Algiers and in 10 more wilayas plus demo students (disabled accounts, claim `demo`), and the QA accounts for
  teammates (`…@debrjournya.test`, claim `qa`). **The QA password comes from the environment only**: the repo is
  public. Safe to run again. `scripts/cleanup.ts` removes either kind by claim.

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
| **A5 Vérifie ta boîte mail** | The address, « Changer d’adresse », a spam hint, « Renvoyer l’e-mail » after 60 s, « J’ai confirmé mon adresse »; `EmailLinkBloc`. Designed by Claude in the former A5 style (no mockup) |
| **Forgot password** | Firebase e-mails a link; the new password is chosen on Firebase's page, then the user signs in again |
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
- **« Pour toi »:** posts within **30 km** (`feedMaxKm`, the same constant in the functions) **and** with some
  availability overlap, best match first.
- **« Tout »:** every open post nationwide, newest first.
- **Search:**
  - accent-insensitive (`fold` in `functions/src/lib/text.ts`, `fold.dart` in Dart);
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

  Accepting takes a place, and the last place marks the post « Pourvue » (the `decide` function).

### F7 — Contact revealed only after acceptance

**D3 Contact révélé** calls `applicationContact`, which returns a row only for an `accepted` application. No
other function ever returns a phone. The screen offers WhatsApp and a phone call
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
- **Inviting:** « Inviter à postuler » calls `invite`, which re-runs the suggestions, so an employer can only
  invite a student the list actually shows.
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
(`km` in `functions/src/lib/geo.ts`). The student's exact position is never used.

**Two implementations, kept in sync:**

- **Dart:** `lib/core/matching/match.dart`, used by the fake backend and the UI.
- **TypeScript:** `functions/src/lib/match.ts` (`availability`, `skillsFit`, `matchScore`) and `geo.ts`, which
  give the real values.
- The same **test vectors** run in `test/unit/matching_test.dart` and in `functions/test/unit/match.test.ts`.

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
apply / decide (callable, one transaction)
   └─ writes notifications/{id}
        └─ sendPush (Firestore trigger)
             ├─ reads the user's device_tokens
             ├─ FCM (sendEach), text in each phone's language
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
- **Verified** on a Galaxy A15 (Android 16) against the former Supabase project on 2026-12-12; to check again on
  Firebase once deployed (`Docs/setup/firebase.md` §5).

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

Flutter tests: all green on Linux on 2026-12-12 (715, goldens included); on the `firebase` branch the
non-golden ones are green and the changed screens' goldens (A5, forgot password, D5 privacy) wait to be rendered on
Linux. **120 server tests** (`functions/`, emulators) green on 2026-12-13. `flutter analyze` is clean.

| Kind | Where | What it checks |
|---|---|---|
| **Widget + golden** | `test/screens/*_test.dart` (22 files), `test/screens/goldens/` | Every screen in **4 variants** (FR / AR × light / dark) at the mockup's size, compared pixel by pixel; interaction tests (taps, typing, navigation) |
| **Robustness** | `robustnessTests` in `test/helpers.dart` | Each screen at 320×640, at text ×1.3, in FR and AR: no overflow |
| **Unit** | `test/unit/` (27 files) | Cubits / Bloc, match score, contact guard, credentials, phone, formatters, text direction, SQLite cache (through FFI), fake backend rules, fake store, session switching, CV content and PDF, push controller, error mapping, Firebase Auth (mocked), Android manifest |
| **End to end** | `test/app_flow_test.dart` | The real app on the fake backend: sign-up → role → profile → feed → apply → employer accepts → contact revealed… |
| **Lint** | `test/lint/` | No raw colours, no `TextStyle(`, no left / right, no hard-coded strings in features; FR / AR ARB parity and descriptions |
| **Server** | `functions/test/` (`npm test`) | Every business rule through the functions as different users on the emulators; clients refused by the security rules; push texts and dead tokens; Dart / TypeScript parity vectors |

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
flutter run                                           # Firebase if firebase.xml exists; else fake data
flutter gen-l10n                                      # after editing .arb files
python3 -I tool/firebase_android_values.py            # google-services.json → firebase.xml
cd functions && npm test                              # server tests on the emulators
cd functions && npm run deploy                        # after the tests; see Docs/setup/firebase.md
```

- **Secrets:** `google-services.json` and `firebase.xml` (public client keys) are gitignored. The functions use
  the project's own service account: no key file exists. The QA password lives only in shells.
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
| Who can read what | Clients can't touch Firestore or Storage (security rules deny all); the Cloud Functions are the only way in and return only what each user may see; a password account must have confirmed its e-mail |
| Phone numbers | Readable only by the owner or the accepted counterpart; returned only by `applicationContact` |
| Contact details in free text | `lib/validate.ts` / `lib/text.ts` in the functions + `ContactGuard` in Dart |
| Student location | Commune level only, never an exact position, never shown to employers (C8 shows the commune name, not km) |
| Abuse limits | 3 open posts (in a transaction), 5 support messages a day, resend of a link after 60 s, Firebase Auth's own rate limits |
| CV | The drawn CV is generated on the phone: no CV data is sent to build it. Its phone-only parts stay in prefs. The uploaded PDF sits in Storage behind the functions, readable only by employers it was sent to |
| Account deletion | `deleteMyAccount` deletes everything attached, then the Firebase Auth user (Law 18-07 / ANPDP) |
| Shared phones | Sign-out clears account prefs, the SQLite cache and CV extras, and unregisters the push token; `sessionAccountProvider` rebuilds every repository for a new account |
| Pushes | No personal data: only the kind and the post title. Sent from a function, never callable by clients; dead tokens are removed |
| Secrets | Never in the repo; console and gitignored files only |

---

## 19. What is not built yet

The remaining Must features:

- **F3:** exam / holiday exceptions to the availability grid.
- **F5:** B5 filters, and more than 50 posts per page.
- **F8:** shift completion, no-shows (2 → 30-day suspension), work history (C10, B12).
- **F10:** D1 notification list (the `notifications` collection already exists) and local reminders before an accepted
  shift (timing still to decide: 2 h before, or the day before + 2 h).
- **F11:** D4 report / block (3 reports from different users hide an item).
- **F12:** C2 employer verification (`verified` is set by the team for now).

**Known issues:**

- **Not deployed yet:** the Firebase project needs its console steps, then the deploy and the seed
  (`Docs/setup/firebase.md`); the confirmation e-mails are to be checked on a phone then.
- **Google sign-in:** hidden, and not built on Firebase yet.
- **Posts after their date:** a one-day post stays open until midnight after its shift, and an employer can
  accept someone on a past post. Both will be fixed with F8.
