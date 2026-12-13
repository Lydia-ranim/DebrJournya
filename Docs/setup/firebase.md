# Firebase: setup, deploy, seed

The app runs only on Firebase (decided 2026-12-13), project **`debrjournya-586af`**:

| Part | What it does |
|---|---|
| Authentication | E-mail + password. Firebase e-mails the links itself: confirm the address at sign-up, reset a forgotten password, confirm a new address (no SMTP to set up) |
| Cloud Functions (`functions/`, region `europe-west1`) | **The only API.** Every read and write of the app is a callable function that checks the rules of CLAUDE.md §3 (the former SQL triggers, RLS and RPCs) |
| Cloud Firestore | The data, same collections and fields as the former tables (`profiles`, `posts`, `applications`…). `firestore.rules` refuses every client: only the functions read and write |
| Storage | « CV importé » PDFs, `cvs/<uid>/cv.pdf`, through the functions only (`storage.rules` refuses clients) |
| Cloud Messaging | The three pushes (new application, accepted, refused), sent by the `sendPush` function when a `notifications` doc is written |

**Secrets:** none to paste anywhere. `google-services.json` holds the project's public client keys: it stays out of
Git (it is ignored) and goes to teammates by hand, not in the group chat. The functions use the project's own
service account; no key file is downloaded. The QA password is typed in your shell only (step 6).

## 1. Console (once, by the project owner)

1. **Plan Blaze** (pay as you go; Cloud Functions need it). Set a budget alert (⚙ *Usage and billing* → *Details &
   settings*), e.g. 10 USD/month: a beta stays far below the free quotas.
2. **Firestore** → *Create database* → *Standard* edition, location **`europe-west1` (Belgium)**: it can never be
   changed later, and the privacy text (D5) says « Union européenne ». Start in *production mode* (the rules are
   deployed in step 4).
3. **Storage** → *Get started* → same location, production mode.
4. **Authentication** → *Get started* → *Sign-in method* → **Email/Password** on (« Email link (passwordless) »
   off). *Settings* → *User actions*: « Email enumeration protection » on. *Templates*: set the sender name to
   « DebrJournya » for the three e-mails (address verification, password reset, e-mail address change); the app sets
   the language (French or Arabic) of each e-mail from the app language.
5. **Project settings** → *General* → *Add app* → Android: package `com.debrjournya.debrjournya`, nickname
   `DebrJournya`. Skip the SDK steps (no Gradle plugin). Download `google-services.json`.

Google Analytics stays **off** (CLAUDE.md §3: no analytics with personal data).

## 2. Build the app against the project (each developer)

```bash
cp ~/Downloads/google-services.json android/app/      # from the project owner, by hand
python3 -I tool/firebase_android_values.py            # writes res/values/firebase.xml (ignored too)
flutter run                                           # Firebase; without firebase.xml: fake data
```

`--dart-define=FAKE_BACKEND=true` forces the fake data even with `firebase.xml`.

## 3. Work on the server locally (emulators, no project needed)

```bash
cd functions && npm install
npm test            # builds, starts the Firestore / Auth / Storage emulators, runs every rule case
npm run serve       # emulators with the functions, UI on http://localhost:4000
npm run seed        # in another terminal: demo + QA data on the emulators (QA_PASSWORD as in step 6)
```

The app talks to the emulators with `flutter run --dart-define=USE_EMULATORS=true` (an Android emulator reaches the
computer at `10.0.2.2`; on a phone add `--dart-define=EMULATOR_HOST=<the computer's IP>`). The links Firebase would
e-mail appear in the emulator UI (*Authentication*) and in the terminal: open one to confirm an address.

Every business rule lives in `functions/src` and has a case in `functions/test/rules.test.ts` (same numbers as the
former `rules.sql`). `npm test` must be green before a deploy.

## 4. Deploy (after the tests are green; ask before deploying)

```bash
npx firebase-tools login           # once, interactive
cd functions && npm run deploy     # functions + firestore rules and indexes + storage rules
```

The first deploy asks to enable a few Google Cloud APIs (Cloud Functions, Cloud Build, Artifact Registry, Eventarc):
say yes. Composite indexes take a few minutes to build; a query that needs one fails with `FAILED_PRECONDITION`
until then (the functions' logs give the link).

## 5. Check on phones

Two Android phones (or one + an emulator image *with Google Play*): a student and an employer, both built after
step 2, notifications allowed.

1. Sign up with a **new** address → « Vérifie ta boîte mail » → the e-mail arrives (check the spam folder) → open
   the link → back in the app, « J’ai confirmé mon adresse » → A6.
2. The student applies → the employer's phone shows « Nouvelle candidature »; a tap opens the applicants.
3. The employer accepts → « Candidature acceptée » on the student's phone; « Voir le contact » shows the phone.
4. Switch the student's app to Arabic, get refused → the push is in Arabic.
5. Sign out → no more pushes to that phone.

If something fails, read the logs: console → *Functions* → *Logs* (or `npx firebase-tools functions:log`). A rule
refusal shows as its name (`post_limit_reached`…); a push answered by FCM with a dead token removes that token.

## 6. Demo and QA data

`functions/scripts/seed.ts` writes the wilayas / communes, the demo employers, posts and students in 11 wilayas
(their accounts are disabled: nobody signs in as them), and the QA accounts of CLAUDE.md §0 (all
`…@debrjournya.test`, one shared password). It is safe to run again.

```bash
cd functions
read -s QA_PASSWORD && export QA_PASSWORD   # typed, never in a file or a chat
gcloud auth application-default login       # once: the seed writes as you (an owner of the project)
npm run seed -- --live                      # both; or --live --demo / --live --qa
```

Before the public launch: `npm run cleanup -- --live --demo --qa` removes every demo and QA account and all that
hangs on them (found by their `demo` / `qa` custom claim).

`verified` (unpaid events allowed, CLAUDE.md §3) is set by the team only: console → Firestore →
`employer_profiles/<uid>` → `verified: true`.
