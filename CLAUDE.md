# CLAUDE.md — DebrJournya

Working notes for Claude (and humans) developing this app. Read this first. Keep it current: when a
decision is made or an open question is answered, update the relevant section in the same change.

## 0. Start here (teammates)

**Set up once**
1. Install Flutter (§2 for the version) and Claude Code; clone the repo, `flutter pub get`.
2. For the real backend, put `google-services.json` in `android/app/` (ask Moussab, by hand; git ignores it) and
   run `python3 -I tool/firebase_android_values.py`. Without it the app runs on fake data: fine for UI work.
3. Run `claude` **from the repo root**: it reads this file and the skills in `.claude/skills/` by itself.
   For server work: Node 22 + Java 21+ (emulators; Android Studio's `jbr` works), `cd functions && npm install && npm test` (`Docs/setup/firebase.md`).
4. Check your machine: `flutter analyze && flutter test` must both be clean before you change anything.

**Work with Claude**
- One feature per session, named by its ID: *« Read CLAUDE.md §9, then build D4 (F11): design first, wait for
  my OK, then tests first »*. `/clear` between features; use plan mode for anything bigger than one screen.
- Ask for **proof**, not « done »: the test output, the golden next to the mockup, FR + AR, light + dark.
- Paste the exact error or a screenshot. For auth or server problems paste the Cloud Functions logs
  (`npx firebase-tools functions:log`).
- Say what is off limits (« don't change anything else ») and ask which files changed.
- Let Claude ask: it must not settle an open question of §9 alone. Write the answer in §9 in the same change.
- Before pushing, read `git diff` yourself; `/code-review` helps. You own what you push.

**Never**
- Paste passwords, OAuth secrets or a service-account key in a chat or a file: console only.
- Change the live project by hand: server code, rules and indexes are deployed from `functions/`, `firestore.rules`,
  `firestore.indexes.json` and `storage.rules` as committed (`npm run deploy`, after `npm test`).
- Enforce a rule only in Dart (§3): in the functions too (`functions/src`), plus a case in
  `functions/test/rules.test.ts`.
- Run `--update-goldens` to make a red test green without looking at the image.
- Hard-code text, colours or left/right (a lint test refuses them).
- Work on the same screen as someone else: say in the group which ID you take, pull before you start.

**Backend switched to Firebase (2026-12-13, branch `firebase`, not merged yet):** Supabase is gone from the
code; Firestore + Cloud Functions + Firebase Auth (§9). Not deployed yet: the project needs the console steps of
`Docs/setup/firebase.md` (owner), then `npm run deploy` and the seed. What follows about the live project and the
« Live problems » describes the former Supabase project until then.

**Where we are (2026-12-10)** — 715 Flutter tests + 7 for the push Edge Function (all green on Linux on 2026-12-12, goldens included), analyze clean, Android release build 25.3 / 27.1 / 28.7 MB (armeabi-v7a / arm64 / x86_64, measured 2026-12-12 on Linux, under the 40 MB budget).
| Built and tested | Must features left |
|---|---|
| Language, onboarding, sign-in / sign-up / code, role (F1) | — |
| Student profile, skills, weekly grid (F2, F3) | Exam / holiday exceptions (F3) |
| Company, create / preview / close / edit a post, 3-post limit (F4) | — |
| Feed, match %, search, categories, details (F5) | Filters B5, more than 50 posts (F5) |
| Apply, statuses, applicants sorted, accept / refuse, CV attached, in-app status count (F6) | — |
| Phone revealed only after acceptance, WhatsApp / call (F7) | Shift completion, no-shows, history (F8) |
| Settings, account deletion, offline lists, FR/AR, dark, D5 help / privacy / terms, CV E1/E3/E4 (F9) | D1 + reminder (F10), D4 (F11), C2 (F12) |

How far « tested » goes: every screen has widget + golden tests; the server rules were run on the live
database (rolled back); the student side was walked through on an Android 10 emulator **on fake data**; on
2026-12-12 both sides were walked through on a Galaxy A15 (Android 16) **against the live project**, and a push
(« Candidature refusée ») arrived on the phone. **Not verified yet:** a real sign-up with a code (SMTP, below),
Google sign-in on a phone. Known gaps to fix with F8: a one-day post stays open until
midnight after its shift; an employer can accept someone on a past post.

**Testing on the live project (teammates)** — test with the QA accounts (`functions/scripts/seed_data.ts`, all
`…@debrjournya.test`, custom claim `qa: true`). **One QA password for all of them, from Moussab in private: the repo
is public, so it is never written in it** (the seed reads it from `QA_PASSWORD` in the shell).
| Account | Role | Use it to test |
|---|---|---|
| `qa.cafe` | employer | C4 at the 3-post limit, C6/C7 (Amina sent, Sofia accepted), C8 invite, C5 close/edit |
| `qa.librairie` | employer | one post with 3 applicants: accept / refuse, « Pourvue » once both places are taken |
| `qa.asso` | employer, verified | unpaid volunteering event (C3 « Non rémunéré »), a refused applicant |
| `qa.employeur.neuf` | employer | no company yet → C1 setup |
| `qa.amina` | student | B10: one sent, one accepted (D3 phone, WhatsApp / call) |
| `qa.karim` | student | B10 « Invitations » (from the café), one viewed |
| `qa.sofia` | student | accepted, refused and sent; CV E1/E3/E4 |
| `qa.etudiant.neuf` | student | role chosen, no profile → B1–B3 setup |

(`qa.etudiant1`, `qa.employeur1`, `qa.etudiant3` were made by hand on the Supabase project for the 2026-12-12
phone test; they are not in the seed.)
To build the app against the live project you need `google-services.json` → `firebase.xml` (§2), from Moussab,
gitignored. Or ask him for the APK. To see a push, sign in on two phones (a student, an employer) and apply /
accept. The data comes back by re-running the seed (`npm run seed -- --live --qa` in `functions/`); remove it with
`npm run cleanup -- --live --qa` (before the public launch, with `--demo`).

**Live problems** — recheck the logs before relying on this; delete a line once its fix is seen in them.
1. **Sign-up e-mails: not verified on Firebase yet.** Firebase sends the confirmation / reset / new-address links
   itself (no SMTP: the Gmail `535` of the Supabase project is gone with it). Proof needed once deployed: a new
   address, the e-mail (spam folder too), the link opened, « J’ai confirmé mon adresse » → A6 on a phone.
2. **Google sign-in: not built on Firebase** (hidden since 2026-12-12; `Docs/setup/firebase.md` has no Google
   step). Bring it back in its own session: `google_sign_in`, the SHA-1s, Google enabled in the console.

## 1. What the app is

DebrJournya (*« Le job qui s'adapte à ton emploi du temps »*) is an **Android-first Flutter app** that
matches **Algerian university students** with flexible work around their timetable:

- **Job** — recurring part-time work (e.g. tutoring Tue/Thu 18–20h)
- **Mission** — a single shift or short series of shifts (the spec calls these "shifts")
- **Événement** — an event, paid or **unpaid volunteering** (unpaid = "Non rémunéré · Bénévolat")

Two roles: **student (seeker)** and **employer** (cafés, shops, associations, event organisers).
Students set availability once, get a match score per post, apply in two taps with an auto-built CV.
Employers post, review applicants ranked by fit, accept. **Phone numbers are revealed only after
acceptance**, then both sides continue by call/WhatsApp. No in-app chat, no in-app payment, the app
never handles wages.

Languages: **French and Arabic (RTL)**, both first-class from the first screen. Launch: Algiers.

Source documents (authoritative, read them when a detail matters):
- `Docs/spec/DebrJournya_spec.md` — product spec & business plan (features F1–F15 in §5.2, screens §6)
- `Docs/TECHNICAL_OVERVIEW.md` — how the app is built: stack, architecture, Riverpod + Cubits, database
  (tables, RLS, triggers, RPCs), offline storage, every feature's implementation (update it with big changes)
- `Docs/design/light/*.png`, `Docs/design/dark/* · sombre.png` — 52 screens × 2 themes (French only)
- `Docs/design/mascot/pro (2).jsx` — the animated mascot / logo "Jobby" (see §8)

## 2. Repo layout & commands

```
/                       Flutter project root (package name: debrjournya, Android only)
├─ lib/
│  ├─ main.dart, app.dart          entry point (loads prefs, ProviderScope); MaterialApp.router
│  ├─ core/theme/                  app_colors.dart (Palette + AppColors, `context.colors`), app_theme.dart
│  │                               (AppTheme, AppFonts, appText()), tokens.dart (Space, Radii, Sizes,
│  │                               AppTypography via `context.type`)
│  ├─ core/l10n/                   app_fr.arb (template), app_ar.arb, generated AppLocalizations,
│  │                               locale_provider.dart (saved language)
│  ├─ core/router/app_router.dart  `Routes` paths + `routerProvider` (go_router)
│  ├─ core/storage/preferences.dart  sharedPreferencesProvider + PrefKeys
│  ├─ core/firebase/               backend_config.dart (Firebase or the fakes), api.dart (callable functions)
│  ├─ core/storage/cache.dart      local database (sqflite): offline copies of the feed and B10
│  ├─ core/widgets/                shared UI kit: app_card, icon_tile, choice_card, page_header, wordmark,
│  │                               loading_dots, app_button, page_dots, text_action, brand_header,
│  │                               round_icon_button, app_text_field, app_checkbox, linked_text,
│  │                               status_banner, coming_soon_screen (stand-in for routes not built yet)
│  └─ features/<feature>/          mascot/ (Jobby), splash/ (A1), language/ (A3), onboarding/ (A2),
│                                  auth/ (sign-in, sign-up, A5 e-mail link, forgot password; data/: Auth +
│                                  Profile repositories, Firebase + fake; domain/: credentials, phone;
│                                  logic/: EmailLinkBloc + the form Cubits), role/ (A6)
├─ functions/           the server (TypeScript, Cloud Functions v2, europe-west1): src/api/ the callables (one
│                       file per feature), src/lib/ rules and maths (match, geo, text, validate), src/push/
│                       FCM; test/ rules.test.ts (every rule, on the emulators) + unit/; scripts/ seed.ts +
│                       seed_data.ts (demo + QA data), cleanup.ts
├─ firebase.json, .firebaserc, firestore.rules, firestore.indexes.json, storage.rules   Firebase config
├─ test/                helpers.dart (fonts, harness, screenGoldens, robustnessTests, resetPrefs),
│                       screens/<screen>_test.dart + screens/goldens/, lint/ (code rules, ARB parity),
│                       app_flow_test.dart (real app end to end), goldens/ (A1 + mascot)
├─ tool/                render_brand_test.dart (logo PNGs), mockup_compare.py (golden vs mockup),
│                       run_linux.sh (desktop preview)
├─ assets/fonts/        Manrope (variable), IBM Plex Sans Arabic 500/700, OFL licences
├─ assets/brand/        logo PNGs for launcher icon / native splash (generator input, not bundled)
├─ android/             applicationId com.debrjournya.debrjournya, label "DebrJournya"
├─ Docs/                spec, designs, mascot (note capital D; README links say docs/ — outdated)
└─ CLAUDE.md
```

Toolchain at creation: Flutter 3.47.8 stable, Dart 3.13.7.

```bash
flutter pub get
flutter analyze                     # must be clean before committing
flutter test
flutter run                         # Firebase if res/values/firebase.xml exists, else fake repos
                                    # (--dart-define=FAKE_BACKEND=true forces the fakes,
                                    #  --dart-define=USE_EMULATORS=true uses the local emulators)
flutter gen-l10n                    # regenerate AppLocalizations after editing .arb files
python3 -I tool/firebase_android_values.py         # google-services.json → res/values/firebase.xml
cd functions && npm test            # server: build + every rule case on the emulators (Java needed)
cd functions && npm run serve       # emulators + functions (UI localhost:4000); npm run seed fills them
cd functions && npm run deploy      # functions + Firestore / Storage rules + indexes (after npm test; ask)
flutter test --update-goldens test/screens/   # only after visually checking the change (§10)
python3 -I tool/mockup_compare.py screen A3 test/screens/goldens/a3_language <out_dir>
python3 -I tool/mockup_compare.py bands "Docs/design/light/A6 · Choix du rôle.png"   # read positions

# Logo pipeline (after changing the mascot painter):
flutter test --update-goldens tool/render_brand_test.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Android: the SDK, JDK and two AVDs live in `~/Android` (`debr` = Android 14, `debr10` = Android 10, 2 GB, the
budget phone). `export JAVA_HOME=~/Android/jdk ANDROID_HOME=~/Android/Sdk` before `flutter build apk`. Run
headless emulators with `-gpu host` (swiftshader crashes on our screens) and always pass `adb -s <serial>`.
Release builds are still signed with the debug key.
Goldens are rendered on Linux: on macOS the ~140 golden variants fail by 1–3 % of pixels (font rendering) while
every other test passes. Don't update them from a Mac; compare a change's pixel count with the same run before it.
If `flutter test` hangs, another `pub get` (VS Code) may hold Flutter's lock: `flutter test --no-pub`.
Desktop preview on that machine: `tool/run_linux.sh` (phone-sized 390×844 window; works around a GTK/GNOME
settings-schema crash). `flutter run -d chrome` fails there (Chrome won't launch from Flutter).

Secrets are passed with `--dart-define` only. **Never commit keys**, `.env` files, `google-services.json` or
`firebase.xml`.

## 3. Hard product rules (enforce in code, mostly server-side)

The **server (Firebase: the Cloud Functions over Firestore) is the source of truth**; the app is a cache + UI.
Anything that is a business rule must be enforced in the functions (`functions/src`), not only in Dart.

| Rule | Value | Where |
|---|---|---|
| Sign-in | E-mail + password, the address confirmed by a link Firebase e-mails; the functions refuse an unconfirmed account. Google hidden and not built on Firebase (`Features.googleLogin`, §9). Phone typed in the profile: mobile starting with 5, 6 or 7 | A4/A5, B1/C1, server |
| Link e-mails | « J’ai confirmé mon adresse » checks; "pas encore confirmée", "Trop de demandes". Resend after 60 s | A5, Firebase Auth |
| Contact reveal | Phone returned by the API **only** for an `accepted` application. Block phone numbers & links in all free text before acceptance | D3, server |
| Paid posts | Pay amount mandatory. Unpaid posts show "Non rémunéré" everywhere | C3, all cards |
| Unpaid events | Employer must be **verified** (free) to post them | C2 |
| Free employer limit | Max **3 active posts** (unpaid included) | C3/C4, server |
| Skills | Max **10** per student, from list or custom | B2 |
| Bio | Max **160** chars | B1 |
| Application status | `sent → viewed → accepted / declined` (UI: Envoyée, Vue, Acceptée, Refusée). Notify student at each change. Unanswered ones expire after a deadline (employers reminded at 48h) | B10, C6/C7 |
| Post status | Ouverte / Pourvue (filled) / Fermée. Shows "x/y pourvues" | C4/C5 |
| Shift completion | After end time, employer marks **completed** or **no-show**. Completed → student work history + CV | C10 (not designed), B12 |
| No-shows | 2 no-shows → student applications suspended 30 days. No-show rate visible to employers | server |
| Reports | 3 reports from different users hide the item until review | D4, server |
| Ratings | Two-way 1–5 stars + tags + optional comment, only after a completed shift | B13, C9 |
| Reminder | Local notification before an accepted shift (spec: 2h; design D2 says "la veille et 2 h avant") — must work offline | D1/D2 |
| Location | Students: **commune level only**, never exact position, never shown to employers. Employer addresses are exact. « Pour toi » only suggests posts **within 30 km** of the student's commune (`feedMaxKm`, same in SQL); « Tout » shows every post | B4, B6, server |
| Post description | Optional (0–1000 chars, no contact details) | C3, server |
| CV | PDF generated **on the phone**; no CV data sent to a server just to build it. Second option: the student's own PDF (« CV importé », 5 MB max, private bucket `cvs`), readable only by employers it was joined to | E1/E3/E4, B9, C7 |
| Ads | None inside the apply flow or after acceptance. No third-party ad SDK collecting personal data | F15 |
| Analytics | Counts and timings only; never names, phones, CV content | — |
| Account deletion | Must exist (Law 18-07 / ANPDP) | D2 |

**Match score** (computed server-side, per query, no ML):
`match = 0.5 × availabilityFit + 0.3 × skillsFit + 0.2 × distanceFit`, each in [0,1].
- availabilityFit = share of the post's hours inside the student's free slots
- skillsFit = share of required skills the student has
- distanceFit = linear from 1 at 0 km to 0 at 15 km
- "Pour toi" (Recommended) tab never shows posts with zero availability overlap. Shown as a % pill.

**Non-functional budgets:** installed size < 40 MB; must run well on a 2 GB RAM Android 10 phone on 3G.
Feed and the student's own applications must open offline from cache.

## 4. Architecture (defaults — change here if we decide otherwise)

- **Client:** Flutter, Material 3, Android only. Feature-first folders:
  ```
  lib/
    main.dart, app.dart          # MaterialApp.router, theme, locale
    core/                        # theme/, l10n/, router/, widgets/ (shared UI kit), utils/, firebase/
    features/<feature>/          # auth, onboarding, profile, availability, feed, post, applications,
                                 # employer, cv, notifications, settings, report, mascot
      data/ domain/ presentation/
  ```
- **Packages in use:** `flutter_localizations`, `intl`, `go_router` (routes in `core/router`),
  `flutter_riverpod` 3 (app-wide state + dependencies; `Notifier`/`NotifierProvider`), `flutter_bloc` 9
  (screen logic: `Cubit` / `Bloc`, see below), `shared_preferences` (device settings),
  `lucide_icons_flutter` (icons — the mockups use Lucide; use the `…Dir` variants for arrows/chevrons so
  they mirror in Arabic), `sqflite` + `path` (local database, §9), `firebase_core` + `firebase_messaging`
  (push, §9; configured from string resources, no Gradle plugin), `firebase_auth` + `cloud_functions`
  (the backend, §9), `pdf` + `share_plus` (F9 CV: PDF made on the
  phone, shared through the system sheet), `file_picker` (« CV importé »: pick the student's PDF); dev:
  `flutter_launcher_icons`,
  `flutter_native_splash`, `sqflite_common_ffi` (runs the database tests on a computer).
- **State (decided 2026-12-10):** **Riverpod** holds what the whole app shares and gives out the repositories
  (session, language, the B1–B3 draft, the data lists). **Bloc** holds one screen's logic when it is more than a
  few fields: the screen creates its Cubit/Bloc in `initState` with the repository from `ref.read`, closes it in
  `dispose`, and draws with `BlocConsumer(bloc: …)`. A `Cubit` for forms (call a method, get a state), a `Bloc`
  for event-driven flows (timers, several triggers). They live in `features/<feature>/logic/`, never import
  Flutter's context or l10n (errors are enums the screen turns into text), and have plain unit tests
  (`test/unit/`). One-off effects (open the next screen, offline banner) go through the `BlocConsumer`
  listener. Done so far: auth (A5 `EmailLinkBloc`; sign-in, sign-up, forgot password Cubits). Good next
  candidates, one per session: C3 Nouvelle annonce, B9 Postuler, C1 Entreprise.
- **Data:** each feature has `domain/` models + an abstract repository with two implementations: Firebase (the
  callable functions), and a fake on the shared `FakeBackend` (tests, and the app run without `firebase.xml`).
- **Still proposed, add when the screen needs it:** `url_launcher` (D3), `flutter_local_notifications`, `flutter_map` (B6). Check the size budget
  before adding anything heavy; record choices here.
- **Backend (Firebase only since 2026-12-13, §9):** Firebase Auth (e-mail + password), Cloud Firestore (the
  collections keep the former table and column names), Cloud Functions as the only API (every rule of §3 lives
  there; `firestore.rules` / `storage.rules` refuse every client), Storage for the « CV importé » PDFs. The app
  calls the functions with `cloud_functions` (`core/firebase/api.dart`), never Firestore directly. Distances
  come from `assets/data/communes.json` (bundled in the functions too). Notifications via FCM; shift reminders
  are local.
- **Premium/ads:** server-side entitlement flags only; D6 is a "Bientôt" placeholder in v1.

## 5. Screens & navigation

IDs match the design file names. ✱ = exists in design but spec had merged/omitted it (we follow the design).

**Getting started:** A1 Splash (animated Jobby) → A3 Langue → A2 Onboarding ×3 (Passer / Suivant /
Commencer) → A4 Téléphone (+ CGU checkbox, error + offline-banner states) → A5 Code SMS → A6 Choix du rôle
(*« Tu pourras ajouter l'autre rôle plus tard »*).
- Student setup: B1 Profil (1/3: photo, nom, université, filière, année, ville, langues, bio) → B2 Compétences
  (2/3) → B3 Préférences (3/3: type de travail, moments préférés) → permissions → student shell.
- Employer setup: C1 Ton entreprise (1/2: logo, nom, type d'activité, wilaya, commune, adresse, téléphone,
  description) → step 2 (probably C2 Vérification) → employer shell.

**Student shell — bottom nav:** Accueil · Candidatures · Mon CV · Profil
- B4 Accueil: greeting, search, filter button, Jobs/Missions/Événements segmented control, Pour toi/Tout tabs,
  Carte link, category chips (Tout, Service, Événements, Tutorat, Vente), post cards (logo, title, employer +
  verified + rating, match %, description, tags, schedule, place, pay, save, Voir), bell → D1.
- B5 Filtres (bottom sheet) · B6 Vue carte (price pins, bottom card, "Liste") · B7 Détail offre · B8 Détail
  événement bénévolat ("Ce que tu y gagnes") · B9 Confirmer (profil, dispos correspondantes, CV joint, petit
  mot) → B9 Candidature envoyée.
- B10 Mes candidatures (Actives / Passées; accepted card → "Voir le contact" → D3) · B11 Enregistrées ✱ ·
  B12 Historique · B13 Noter l'employeur · B14 Aperçu du profil public ✱.
- E1 Mon CV (completeness %, auto-filled sections) → E2 Choix du modèle (Moderne/Classique, FR/AR) → E3 Aperçu
  & édition (tap a section to edit; "via DebrJournya" tags; bottom: template, photo, reorder, Exporter) → E4
  Export & partage (download, share, "CV par défaut" toggle).

**Employer shell — bottom nav:** Annonces · Candidats · Alertes · Entreprise
- C4 Mes annonces (filters Toutes/Ouvertes/Pourvues/Fermées, FAB "+ Publier") → C3 Nouvelle annonce (type,
  titre, catégorie, payé/non rémunéré, montant + "par" unit, date unique/récurrent + days, début/fin, adresse
  prefilled, nombre de personnes, compétences, langues, description, Brouillon) → C3 Aperçu (feed card preview,
  récap, "N étudiants à moins de 10 km disponibles") → F Succès → C5 Détail de l'annonce ✱ (stats, Voir les
  candidats, Candidats suggérés, Modifier, Clôturer).
- C6 Candidats (Meilleure correspondance / Plus récents) → C7 Détail du candidat (message, skills, CV joint,
  avis, Signaler ou bloquer, Refuser / Accepter) · C8 Suggestions ("Inviter à postuler") · C9 Noter le candidat ✱.
- C2 Vérification (steps, upload "justificatif d'activité", badge preview).

**Shared:** D1 Notifications · D2 Réglages (langue, profil, disponibilités, notification toggles, aide,
confidentialité, CGU, déconnexion, supprimer le compte) · D3 Contact révélé · D4 Signaler / bloquer (bottom
sheet, anonymous, reasons, block toggle) · D5 Aide / Confidentialité / CGU ✱ (tabs, FAQ, contact form) ·
D6 DebrJournya Plus (placeholder).

**Reusable states (F):** Aucun résultat · Fil vide · Chargement (skeleton) · Erreur avec réessai · Pas de
connexion · Succès · Autorisation notifications · Autorisation position. Build these once as shared widgets.

**Not designed yet (must be designed in the existing style before/while building):** C10 mark shift
completed/no-show · student "Profil" tab hub · employer "Candidats", "Alertes", "Entreprise" tabs · employer
onboarding step 2 · public employer page (tap employer card in B7) · edit post · weekly availability grid
(see §9) · sponsored feed card.

## 6. Localisation (FR + AR)

- Use `flutter_localizations` + ARB files (`lib/core/l10n/app_fr.arb`, `app_ar.arb`), French as template.
  **No hard-coded user-facing strings** in widgets. Key names: `<screen><Thing>` (`languageTitle`,
  `b4SearchHint`…), shared words `common*`. Every FR key has an `@key` description (tested).
- Text that must appear in a specific language whatever the app language (A3 titles/cards) comes from
  `lookupAppLocalizations(Locale('fr'|'ar'))`, wrapped in its own `Directionality`.
- Language: the user's choice is saved (`localeProvider`); until then Arabic phones get Arabic, others French.
- **All designs are in French; Claude writes the Arabic strings.** Use Modern Standard Arabic, natural and
  short (not word-for-word), consistent terminology. Keep a glossary in `app_ar.arb` descriptions for key
  terms: Job → وظيفة, Mission → مهمة, Événement → فعالية, Bénévolat → تطوع, Candidature → طلب / ترشّح,
  Postuler → قدّم طلبك, Match % → نسبة التوافق, Non rémunéré → غير مدفوع. Revise the glossary here if changed.
- Arabic is RTL: rely on `Directionality`; use `EdgeInsetsDirectional`, `AlignmentDirectional`,
  `start/end` — never `left/right` for layout. Mirror directional icons (back/chevrons), not logos/media.
  Numbers: Western digits (0–9) in both languages; currency "DA" (FR) / "دج" (AR).
- The A3 Arabic card already shows target style: «العربية» / «التطبيق كاملاً بالعربية، من اليمين إلى اليسار.»
- French copy uses informal "tu". Design copy is feminine for the sample user ("acceptée", "Ponctuelle") —
  gender handling is an open question (§9); until decided, prefer neutral phrasing.

## 7. Design system (tokens measured from the mockups and the mascot file)

Mockups are 390 pt wide (exported @2x = 780 px). Style: calm, rounded, flat cards with thin borders, pill chips.

| Token | Light | Dark |
|---|---|---|
| background | `#FAF8F2` | `#0E1412` |
| surface / card | `#FFFFFF` | `#161E1B` |
| border / line | `#E9E5DA` | `#23302B` |
| text primary (ink) | `#111414` | `#E8E4D8` (approx.) |
| text secondary (ink2) | `#3E4544` | muted grey-green |
| primary button bg | `#2D3536` (soot) | `#A3B8A9` (sage) with dark text |
| moss (brand "Journya", progress) | `#697C70` | — |
| eucalyptus (match pill, active nav, FR tile) = `greenTile` | `#98AA9D` | `#3F5847` |
| mist (blue accents, unpaid tag, AR tile) = `blueTile` | `#B3C9D6` | `#34495A` |
| plaster (chips/neutral fills) | `#F2EFE2` / `#EFECE3` | — |
| danger / urgent / report | `#B5533C` | `#E3A08D` (salmon) |
| danger soft bg (Refusée, error box) | `#F6E4DE` | dark red tint |
| info soft bg (Envoyée, info banners) | `#E7EFF3` | dark blue tint |
| mascot body | `#5F8069` | same |

- Use `tokens.dart` only: `Space` (page margin 20, card padding 23 measured from the outer edge), `Radii`
  (card 23, tile 20, field 18, button 16, pill), `Sizes` (tile 64, round button 44, button 52) and
  `context.type` (display 28/w800, lead 15/w500, hero 28.5/w800, leadLarge 16.3/w500, cardTitle 22/w800,
  body 15/w500, button 16.4/w700, action 15.3/w700, tileLabel 22/w800, fieldLabel 14.5/w700,
  input 16.3/w600, inputPrefix 16.3/w800, caption 13.3/w600, control 14/w500, banner 14/w700).
- Forms: field border `fieldBorder` (`#D3CEBF` / `#2E3D36`); errors use `danger`, which is salmon
  `#E3A08D` in dark mode (measured on A4 dark). Status banners use primary/onPrimary.
- Illustrations (A2) are `CustomPainter`s in a fixed 300-pt box, scaled down on small screens, coloured
  only from tokens (`greenSoft`, `infoSoft`, `skeleton`, `paper`, `shadow`…). The A2 CV sheet stays white
  in dark mode, as in the dark mockup.
  Measure before adding a value; add it as a token, not inline.
- Typography (bundled): **Manrope** variable font for Latin; **IBM Plex Sans Arabic** Medium/Bold as fallback
  for Arabic. Use `appText(size:, weight:, wght:)` — it sets both `fontWeight` and the `wght` axis (needed
  for the variable font); `wght` allows in-between weights (A1 tagline uses 550).
- Measured text: wordmark 32 pt / w800 / letter-spacing −0.02em; splash tagline 15 pt / wght 550 / −0.07.
- Brand wordmark (`core/widgets/wordmark.dart`): "Debr" in ink + "Journya" in moss (dark: `#7F9C88`);
  always Latin and LTR, also in Arabic.
- Loader (`core/widgets/loading_dots.dart`): 3 dots Ø7.5 pt, 16 pt apart; light soot/moss/eucalyptus,
  dark `#A3B8A9`/`#7F9C88`/`#3F5847`; pulse wave 1.2 s; still when reduced motion.
- Dark mode is a faithful mirror of light; primary action colour flips from soot to sage.
- Note mock glitch to ignore: D2 toggles render on their own rows — put them trailing on each tile.

## 8. Mascot "Jobby" (animated logo)

`Docs/design/mascot/pro (2).jsx` is a React canvas prototype of the animated logo, variant **"Jobby Pro"**:
a green briefcase (`#5F8069`, plastic shading) with a handle, dashed stitching (`rgba(255,255,255,.35)`), round
glasses, a smile, a soot bow tie, and a notepad (soot top strip, mist ruled lines) with a pen that scribbles.
No metal parts. Pad on the left.

- Geometry (0–100 box): body `M14 34 H86 Q95 34 95 43 V77 Q95 86 86 86 H14 Q5 86 5 77 V43 Q5 34 14 34 Z`;
  handle `M37 37 V27 Q37 19 45 19 H55 Q63 19 63 27 V37 H57.5 V28.5 Q57.5 25 54 25 H46 Q42.5 25 42.5 28.5 V37 Z`
  (drawn behind the body); stitching rect (10,39,80,42) r6; face centre (50,55) scale 0.95; notepad at
  (50−36, 78) rotated +0.22 rad, 25×30.
- States: `default` (au repos, idle bob/blink), `working` (prend des notes — pen writes, line grows),
  `sleeping` (endormi). Tap = "poke" → jump. Supports light/dark theme.
- **Body, face, glasses, bow tie and the pose simulation came from an external `bot-avatars` library that
  is NOT in the repo**; they were redrawn by hand to match A1. **Implemented** in `lib/features/mascot/`:
  - `jobby_sim.dart` — `JobbySim` (ChangeNotifier): bob, squash/stretch, tilt, blinks (seeded random),
    writing/sleep blend, `poke()` hop; `seek(t)` gives a level still pose.
  - `jobby_painter.dart` — `JobbyPainter` (CustomPainter, 0–100 box, repaints from the sim).
  - `jobby.dart` — `Jobby(size, state, animate, interactive, stillTime)`; tap = hop; still under reduced motion.
  - Scale: on A1 the box is 153.5 pt (case 138 pt wide), shifted +5 pt so case+notepad look centred.
- Launcher icon + native launch screen are rendered from the same painter (see §2 logo pipeline).
- Usage: A1 splash (`working`), later onboarding header & A4 (small, can be `animate: false`), empty states.

## 9. Decisions log & open questions

**Firebase only (user, 2026-12-13; replaces every Supabase item below):** the backend is Firebase project
`debrjournya-586af`, nothing hybrid; work on the branch `firebase`. Same structure: Firestore collections with the
former table names and column names (`profiles`, `student_profiles`, `employer_profiles`, `posts`,
`applications`, `invitations`, `notifications`, `device_tokens`, `support_messages`, `wilayas`, `communes`); the
functions return the same JSON rows the SQL RPCs did, so the Dart models didn't change. Calls made by Claude:
- **Cloud Functions are the only API** (Blaze plan, OK'd by the user): a callable per former RPC / guarded write,
  region `europe-west1`; `firestore.rules` and `storage.rules` deny all clients. Why: Firestore triggers can't
  refuse a write the way the SQL triggers did, and one path keeps the rules in one place. The app has no
  `cloud_firestore` (size budget; its offline copies stay in sqflite).
- The rules keep their SQL names in the errors (`HttpsError('failed-precondition', 'post_limit_reached')`), so
  `mapDbError` kept its table. Transactions replace the triggers that counted places; deterministic ids replace
  unique constraints (application and invitation `<post>_<student>`). `applications.employer_id` is stored (the
  former join) so an employer's applicants are one query.
- **E-mail confirmation by link** (user's choice): Firebase has no e-mailed code. A5 is « Vérifie ta boîte mail »
  (« J’ai confirmé mon adresse » reloads the account; also checked when the app comes back to the front; resend
  after 60 s). An unconfirmed password account counts as signed out in the app and the functions refuse it
  (`email_verified`). Forgot password: Firebase's own page sets the new one, so the app's « Nouveau mot de passe »
  screen and the recovery deep link are gone. Réglages « Changer d’e-mail »: the password, then a link to the new
  address (`verifyBeforeUpdateEmail`); the address changes when it is opened. The e-mails follow the app language.
  Firebase sends them itself: no SMTP. The preview (no Firebase) confirms at once (« Aperçu sans serveur »).
  Screens designed by Claude in the A5 style (no mockup), goldens to render on Linux.
- Google / Facebook sign-in stay hidden and are not built on Firebase yet (they throw `UnsupportedError`).
- **Data: reseeded, not copied** (user): the Supabase project held only demo and QA data. `functions/scripts/seed.ts`
  writes the same demo and QA data (same ids, same people), `cleanup.ts` removes it by custom claim. The Supabase
  project is left alone (the user removes it later); `supabase/` is gone from the repo (git history keeps it).
- Distances use the communes of `assets/data/communes.json`, copied into the functions at build (no PostGIS).

**Decided (2026-11-27):**
- A1 Splash built: dots are an **animated loader**; launcher icon + native splash use Jobby on `#FAF8F2`
  (dark `#0E1412`). Splash waits for `max(bootstrap, 1.8 s)` then `onReady` (currently a no-op until A3).
- Arabic splash tagline: « عمل يناسب جدولك الزمني ». Initial locale = Arabic if the phone is Arabic, else French.
- Flutter project lives at the repo root; Android only; package `debrjournya`, org `com.debrjournya`.
- `pro (2).jsx` is the animated logo/mascot → port to Flutter (§8).
- Arabic: Claude writes all Arabic strings (§6).
- Where design and spec differ on merged screens, follow the **design** (B11, B14, C5, C9, D5 are separate) —
  *proposed, confirm.*
- Order: language choice (A3) **before** onboarding (A2) — *proposed, confirm.*
- A2: "Passer"/"Commencer" save `onboardingSeen`; splash routes language? → onboarding? → A4. Slide-3
  badge = Lucide `sparkle` + a drawn plus (no single icon matches). Arabic leads were reworded so they
  break into balanced lines.
- Phone input rules (kept from A4 for B1/C1): accepted with or without the leading 0 (also pasted +213…),
  valid = 9 digits starting 5/6/7, grouped `0661 23 45 67`, stored as `+213…`, box stays LTR in Arabic.
  E-mail and password boxes also stay LTR. Offline → top banner for 4 s.
- *(Superseded 2026-12-13 by « Firebase only » above, like the other Supabase items.)*
  **Backend (decided 2026-11-27):** Supabase project `DebrJournya` (ref `owqidxoazgcndjlcnano`,
  eu-west-1). Real backend as we go: each screen ships with its tables + RLS. **One role per account (v1).**
- **Sign-in (changed 2026-11-27, replaces phone OTP — no SMS provider):** e-mail + password, plus Google and
  Facebook (Supabase browser OAuth, back to the app via the deep link
  `com.debrjournya.debrjournya://login-callback`). Facebook is built but hidden (`Features.facebookLogin`).
  Dashboard steps: `Docs/setup/auth_providers.md`. No mockups for these screens: they reuse the A4 style. The
  **phone number is asked in the profile (B1 / C1)**, not verified, `+213[567]xxxxxxxx` checked in the DB,
  private until acceptance (spec F1/F7 adjusted).
- **Sign-up code (2026-11-29):** custom SMTP (Gmail) + the « Confirm signup » template with `{{ .Token }}`:
  sign-up → « Vérifie ton e-mail » → `verifyOTP(type: signup)` → signed in. No link, no redirect. The number of
  boxes is `Credentials.codeLength` and **must equal « Email OTP length » in the dashboard (8)**: change both
  together. The **reset-password** e-mail still holds a link, so it keeps its redirect, the deep link and the
  router's `passwordRecovery` listener (Google needs the deep link too). Sign-up answering 500 = SMTP refused:
  look for `535` in the auth logs (Gmail wants an *app password*).
- **No sign-up code (user, 2026-12-02; reversed 2026-12-10, see below):** a new account is signed in at
  once and goes to A6. Needs « Confirm email » **off** in the dashboard; `signUp` returns the user when the server
  sends a session, else null and the code screen opens as before (so the app works with either setting). Known
  cost: an account can be made with an address its owner doesn't control. Reset password still uses the
  e-mailed link/code. `FakeAuthRepository(confirmEmail: true)` tests the code path.
- **Codes again (user, 2026-12-10, replaces the item above):** sign-up, a new e-mail (Réglages) and a forgotten
  password all use an 8-digit e-mailed code. Gmail SMTP with an app password; « Confirm email » on, « Secure email
  change » off; steps in `Docs/setup/auth_providers.md` §1. The app needed no change for it (it handles both
  settings). The preview (no `env/dev.json`) asks for the code too and shows it on the code screen (« Aperçu sans
  serveur : le code est 12345678 »); tests still pick `confirmEmail` themselves.
- Kept per account, also in the fakes: a new account on the same phone never inherits the previous one's role
  (`FakeProfileRepository` keys roles by user id; it used to hold one role for everybody, so after an employer
  signed out a new sign-up landed on C1).
- Pickers (`showPickerSheet`) work out their list only when the search changes and never open the keyboard
  by themselves: it opens when the search box is tapped (opening with the sheet lagged on B1 « Université » /
  « Ville »).
- B4: the avatar in the greeting opens the « Profil » tab.
- **Logo after setup (user, 2026-12-02):** every tab of both shells has the logo row (still Jobby + wordmark,
  `BrandHeader`) at the top, via `features/shell/brand_frame.dart`; pushed screens keep their own top bar.
  Goldens re-rendered on Linux (2026-12-12). The employer tabs C4 and C6 start 8 pt under the logo
  row (not the mockup's 21 pt from the status bar), so C4's list clears « Publier » (user, 2026-12-12).
- **Demo offers on the live project (user, 2026-12-12):** `supabase/seed/demo_posts.sql` adds 4 demo employers
  around Algiers (Alger-Centre, Hydra, Kouba, Bab Ezzouar) and 11 posts so the real feed isn't empty. The accounts
  can't sign in (no password, `.invalid` address, `raw_user_meta_data.demo = true`), so nobody can accept on them
  and their phones are never revealed. Re-runnable (fixed ids). Remove them all before the public launch:
  `delete from auth.users where raw_user_meta_data ->> 'demo' = 'true';` (cascades to their posts and applications).
- **The preview keeps you signed in:** without `env/dev.json` the fakes save accounts, the session, roles and
  profiles in prefs (`FakeStore`, keys `fake.*`, not cleared on sign-out); posts and applications still start
  from the sample data at each launch. With Supabase the session is kept by `supabase_flutter` itself.
- **Local database (user, 2026-12-10):** `sqflite`, minimal: it holds only the offline copies of the feed,
  the student's own profile (key `student_profile`, since 2026-12-12: greeting, « Mon CV », Réglages offline) and
  « Mes candidatures » (`core/storage/cache.dart`, file `debrjournya.db`, tables `cached_lists` + `cached_rows`,
  rows as the server's JSON). Opened in `main()`; settings stay in SharedPreferences. Sign-out empties it. The
  copies once kept in prefs (`cache.…`) are removed at start. Widget tests use `MemoryListCache`;
  `test/unit/cache_test.dart` runs the SQLite one through `sqflite_common_ffi`.
- **Account e-mail and password (user, 2026-12-10):** D2 has a « Compte » group: « E-mail » (shows the address,
  opens « Changer d’e-mail ») and « Mot de passe » (« Changer le mot de passe »), both in `features/settings/`,
  both ask for the current password (checked by signing in again with it). An e-mail change sends a code to the
  new address (with « Confirm email » off Supabase would change it at once, `changeEmail` returns true; the app
  handles both); dashboard steps in `Docs/setup/auth_providers.md` §1. A
  Google account shows its address « via Google » and nothing to change. Screens designed by Claude in the B1
  style (no mockup). Goldens re-rendered on Linux (2026-12-12).
- **Push notifications (user, 2026-12-10, reverses « no push for the beta »):** FCM, three pushes only:
  new application → employer; accepted / refused → student. A trigger writes `public.notifications` (the future D1
  list), which calls the Edge Function `push` through pg_net (URL + shared secret in Vault; without them nothing is
  sent). Texts: kind + post title, no personal data, in the language of the app on that phone (sent with the token
  in `device_tokens`, again when the language changes). The app registers the token once a user with a role is home
  (`PushScope` around both shells, `PushController`), unregisters at sign-out; a push while the app is open shows as
  a page banner and refreshes the lists; a tap opens C6 for that post or B10. Firebase config comes from
  `google-services.json` through `tool/firebase_android_values.py` (both files gitignored; no Gradle plugin). iOS:
  no push yet. Setup and checks: `Docs/setup/push_notifications.md`. The SQL is applied on the live database
  (2026-12-12, `rules.sql` 143/143). Verified 2026-12-12 on a Galaxy A15: refusal → `push` 200 → « Candidature refusée » on the phone (after
  `FCM_SERVICE_ACCOUNT` was replaced by the whole service-account JSON; a broken value answers 500 « private_key is
  not a PEM key »).
- **D5 (2026-12-10):** one screen `features/help/help_screen.dart` on three tabs (`/help`, `/privacy`, `/terms`; the
  last two also before sign-in). FAQ and the privacy / terms texts written by Claude from §3 (**to be checked by
  someone who knows Law 18-07 before launch**). « Nous écrire » saves to `support_messages` (no read access for
  users, 5 a day, read in the dashboard); before sign-in the form is replaced by « Connecte-toi pour nous écrire ».
  D2 has an « À propos » group with the three rows. Goldens re-rendered on Linux (2026-12-12).
- **F4 edit a post (2026-12-10, decided by Claude, confirm):** C5 « Modifier » → C3 in edit mode (`editing:`), saved
  directly (no preview). The type never changes; once someone is accepted the dates, hours and pay are locked (they
  agreed to them); places can't go below the accepted count and set « Pourvue » / « Ouverte »; a closed post can't
  change. SQL: `private.guard_post_update` (depth 1 only, so accepting still works). Applicants' stored match is not
  recomputed. `c5_post` goldens show « Modifier » next to « Clôturer » (as in the mockup); goldens re-rendered on Linux (2026-12-12).
- **F9 CV (2026-12-10, designed by Claude where the mockups had no answer, confirm):** E1 is the « Mon CV » tab, E3
  `/cv/edit`, E4 `/cv/export` (`features/cv/`). The CV = the profile + accepted applications that started (« via
  DebrJournya »; unpaid → « Bénévolat ») + `CvExtras` kept **only on the phone** (prefs `cv.extras`: summary if
  changed, hand-added experiences, interests, CV language), cleared at sign-out. One template; FR or AR chosen on E3.
  The PDF (`cv_pdf.dart`, IBM Plex Sans Arabic for both scripts, A4) is made on the phone; short mixed-script lines
  go through `directionRuns` (the pdf package drops spaces at script changes). E4 shares it (`FileSharer`); no
  « Télécharger » (the share sheet saves to Files), no E2, photo or reordering yet. « CV par défaut » (`cv.attach`,
  on by default) is read by F6. E1 « Mes infos » edits the profile and comes back to E1 (`editReturn`).
  Goldens re-rendered on Linux (2026-12-12). A plain-text TopBar action (E3 « Enregistré ») adds 8 pt at the end
  to sit on the 20 pt margin, like TextAction.
- **F6 CV joint (2026-12-10, decided by Claude, confirm; extended 2026-12-12 by « CV importé » below):** no CV file is uploaded. The application stores only the CV
  language (`applications.cv_language`, null = none, set once); C7 « Voir » (`/candidate/:id/cv`) draws the CV on the
  employer's phone from `post_applicants` (profile fields, no phone / e-mail; the student's phone-only parts and
  « via DebrJournya » experiences are not included yet). B9 offers the CV or « Ne pas joindre de CV », preset from
  « CV par défaut ». Status alerts = a count on « Candidatures » (decisions newer than `decisionsSeen`, phone only;
  the first list loaded counts as seen). Goldens re-rendered on Linux (2026-12-12).
- **Nearby feed, optional description (user, 2026-12-12):** « Pour toi » (the default tab) only suggests posts
  within 30 km of the student's commune that fit their free slots (a student in Annaba gets no Batna suggestions);
  « Tout » and its search show every post, wherever it is, for when they want to look further. 30 km was picked by Claude (confirm): it covers a big city and its suburbs and
  crosses wilaya borders where towns touch. The post description is optional; B7 / C5 / the card hide it when empty.
  The application message, the bio and the company description were already optional. Migration
  `20261212090000_optional_description_nearby_feed.sql`, rules cases 140–142.
- **« CV importé », a second CV option (user, 2026-12-12; storage choice confirmed by the user):** E1 has a « Ton
  propre CV (PDF) » card (`cv_file_card.dart`): import a PDF (5 MB max, checked on the phone and by the bucket),
  replace, remove. It lives in the private Storage bucket `cvs` at `<student id>/cv.pdf`, its name in
  `student_profiles.cv_file_name`. B9 offers it as a third choice (drawn CV / my PDF / none) only while there is
  one; the application stores `cv_file = true` (never with `cv_language`; trigger `cv_file_missing` if no file).
  C7 shows « CV importé (PDF) »; « Voir » downloads it (`cvs_select`: the student, or an employer who received an
  application with it joined) and opens the system sheet. **Decided by Claude, confirm:** the file is shared as
  the student made it, so the « no contact details before acceptance » rule can't apply to it; E1 says so
  (« L'employeur voit ce fichier tel quel, coordonnées comprises ») and C7 hides the file name. In the preview the
  file is kept in prefs (`fake.backend`, base64). Migration `20261212120000_cv_upload_suggestions.sql`, rules
  162–167. (Ported to the functions on 2026-12-13.)
- **C8 « Candidats suggérés » + invitations (user, 2026-12-12):** C5 has a second row (mockup) with the count;
  C8 (`posts/employer/suggestions_screen.dart`, `/employer/post/:id/suggestions`) lists, for an open post,
  onboarded students within 30 km (`feedMaxKm`) free on some of its slots who haven't applied, best match then
  nearest, 30 max. Shown: « Lina B. » (first name + last word's initial, same in SQL), studies, **commune name**
  (not km, user's choice), match %, « Libre … » (`Fmt.freeMoments`). « Inviter à postuler » writes `invitations`
  (only for a student C8 shows: `private.can_invite`). The student sees « Invitations » on top of B10 « Actives »
  (`my_invitations()`) until they apply or the post closes; no push for it yet. D2 (students) has « Visible par
  les employeurs » (`student_profiles.visible_to_employers`, on by default). Rules 150–161.
- **Sample data in every region (user, 2026-12-12):** the preview (`fakeBackendProvider`) seeds
  `FakeBackend.seeded(nationwide: true)`: on top of Batna, ~25 employers/posts and ~20 students in Alger, Oran,
  Constantine, Annaba, Sétif, Tlemcen, Béjaïa, Tizi Ouzou, Blida, Biskra, Ouargla (`FakeNation`). Tests keep
  the Batna data only (`testBackend()`), so goldens don't move. Live: `supabase/seed/demo_wilayas.sql` (run after
  the migration; demo accounts as in demo_posts.sql, removed the same way).
- **Google sign-in hidden (user, 2026-12-12):** the « Continuer avec Google » button (and the « ou » above it) is
  gone from sign-in and sign-up, behind `Features.googleLogin = false` like Facebook. The code, the deep link and
  the dashboard setup stay; accounts already made with Google keep working. Goldens re-rendered on Linux (2026-12-12).
- **Fixes after the phone test (user, 2026-12-12, SM A155F, Android 16):** every bottom sheet goes through
  `showAppSheet` (`core/widgets/app_sheet.dart`), which keeps its content above the navigation bar or the
  keyboard (`useSafeArea` covers the top and sides only; the last button sat under the 3-button bar). A 5xx from
  Supabase Auth is not « Pas de connexion » (`AuthRetryableFetchException` with a status code = server error).
  `myStudentProfileProvider` has no automatic retry (Riverpod 3 retried for ~40 s while the router and E1 waited);
  screens offer « Réessayer ». The B1–B3 draft is saved on the phone as it is typed (`PrefKeys.studentDraft`,
  cleared at the end of B3 and at sign-out). Coming back to the app reloads « Mes candidatures », the applicants
  and the employer's posts (`PushScope`, `AppLifecycleListener`). B9 scrolls its contact refusal into view.
  `c8InviteSent` has no final full stop (the short name ends with one). Material pickers and dialogs take
  their container colours from the tokens (`AppTheme`), not from the seed. C8: « Libre … » sits beside the
  button and wraps there, as in the mockup (stacked only when narrower than 96 pt).
- **Next, asked by the user (2026-12-02), not built:** sign-in with a username or e-mail (needs a username
  column, a migration and a lookup that doesn't leak e-mails — plan it first); a richer employer side with a
  logo upload (Storage + image picker, design first).
- `profiles` (id = auth user, phone, role, locale) created by a trigger at sign-up; users read/update only
  their row; `role` is set once (guard trigger). Signed-in routing: cached role (prefs) → home; none → A6.
  A finished sign-in on a sign-in screen (password or social) is picked up by the router from the auth
  stream. Supabase gives the same error for a wrong and an expired code: told apart by the code's age.
  3 tries per code, resend after 60 s.
- A3: titles always in both languages; each card in its own language and direction; the lead follows the
  app language. Picking saves the language; a returning user skips A3 (splash → next step).

**Wave 1 check (2026-11-29):** every wave-1 screen is built on Supabase (design:
`Docs/superpowers/specs/2026-11-27-mvp-wave1-design.md`; its « Calls made by Claude » apply). Bugs found and
fixed, each with a test: numbers disguised with `/ , ( )` or spaced out got past the F7 block (Dart + SQL);
the live search was accent-sensitive (the fake was not); an accepted student deleting their account never
freed the place; a session that expired left the previous account's role and lists to the next one
(`PrefKeys.accountId`); one-word segments broke mid-word at large text. SQL: `20261129020000_rule_fixes.sql`.
The fakes can hide server differences: every rule needs a case in the server tests too (since 2026-12-13
`functions/test/rules.test.ts`; then `supabase/tests/rules.sql`).
Not exercised yet: see §0.

**Wave 2 decisions (user, 2026-11-29):** Claude designs the screens without mockups (C10, date exceptions,
edit post, Alertes tab) in the existing style · one CV template, FR or AR; what employers see has no phone or
e-mail before acceptance, the student's own export keeps them · ~~no push for the beta~~ (reversed
2026-12-10, see « Push notifications » above): in-app notifications (D1) + local reminders.

**MVP plan (decided 2026-11-27):** ship the **core loop** first, UI on fake data, one screen per review:
- **Wave 1 (now):** foundations ✓ · A3 ✓ · A2 ✓ · sign-in (e-mail/Google/Facebook) ✓ · code ✓ · A6 ✓ · B1 · B2 · B3 · availability grid · student shell + B4 ·
  feed states · B7(+B8) · B9 · B10 · D3 · C1 · employer shell + C4 · C3 + aperçu + succès · C5 · C6 + C7 · D2
  minimal: all built and tested ✓ (awaiting sign-off).
  Tabs without a screen yet show `ComingSoonScreen`.
- **Wave 2 (before the 10 Dec beta):** B5, availability grid, E1/E3/E4, B12 + C10, D1, D4, C2, C5,
  permission screens. Then Supabase behind the same repositories.
- **Wave 3 (after beta, Should):** B6, B11, B13/C9, C8, B14, D5, D6, E2.

**Open (ask / confirm before building the affected part):**
1. *Decided:* availability = 7 × 4 grid (« Mes disponibilités »); date exceptions still to build (F3).
2. *Decided:* the CV employers see has no contact details before acceptance (wave 2 decisions).
3. *Decided:* all 58 wilayas, communes from `assets/data/communes.json`, commune-level location.
4. *Decided:* Claude designs the screens without mockups.
5. *Decided:* one CV template, FR or AR.
6. **Premium / Boost / ads (F13, F15):** out of v1 except server flags and D6 placeholder?
7. *Decided:* one role per account in v1.
8. *Decided:* neutral French wording (no gender asked).
9. Minor: "Urgent" tag has no field in C3; is "Temps plein / Avec contrat" a real filter; reminder timing
   (2h vs veille + 2h); Arabic font choice.
10. **Milestone target:** Sprint 1 due Thu 10 Dec 2026 (private beta, F10 notifications, F11 report/block);
    final submission Fri 8 Jan 2027 (all Must features F1–F11).

## 10. Working conventions

- **Screens are built one at a time and signed off before the next one.** Definition of done per screen:
  1. built only from `core/widgets` + tokens + ARB keys (FR and AR written together);
  2. route added in `app_router.dart`, wired to the previous/next screens;
  3. `test/screens/<screen>_test.dart` with `screenGoldens(name, build, height: mockupPx/2)` (4 variants at
     the mockup's pixel size), `robustnessTests` (320×640, text ×1.3, FR+AR) and interaction tests;
  4. `tool/mockup_compare.py screen <ID> …` until every band is within ~1–3 px (FR light + dark), AR checked
     by eye for mirroring;
  5. `flutter analyze` clean, full `flutter test` green (includes `test/lint`: no raw colours, no
     left/right layout, no `TextStyle(`/hard-coded text in `lib/features`; FR/AR key parity);
  6. show the comparison to the user → sign-off → commit on `main`.
- Tests that reach screens with the animated mascot can't use `pumpAndSettle` (it never settles): pump
  fixed durations instead. Goldens run with reduced motion, so Jobby is still there.

- Run `flutter analyze` and `flutter test` before saying something is done; report failures honestly.
- Build shared UI components (buttons, chips, cards, inputs, status pills, empty states, bottom nav) in
  `lib/core/widgets/` first and reuse them; match the mockups pixel-close in both themes and both directions.
- Every screen must work in FR + AR and light + dark; check RTL on each new screen.
- Prefer small, focused commits. Don't commit secrets. Work happens on `main` (the user keeps a single
  branch); commit after each sign-off, push when the user asks.
- When the spec and the design disagree, don't silently pick one: check §9, and ask if it isn't decided.
