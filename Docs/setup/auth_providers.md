# Sign-in setup (Supabase project DebrJournya)

Project ref: `owqidxoazgcndjlcnano` · Dashboard: https://supabase.com/dashboard/project/owqidxoazgcndjlcnano

Values used below:

| Name | Value |
|---|---|
| Supabase callback URL | `https://owqidxoazgcndjlcnano.supabase.co/auth/v1/callback` |
| App redirect (deep link) | `com.debrjournya.debrjournya://login-callback` |
| Android package name | `com.debrjournya.debrjournya` |

Secrets (client secrets, app secrets) go **only** into the Supabase dashboard. Never in the code, the
repo or a chat.

---

## 1. E-mail + password with a code (Supabase only)

Since 2026-12-10 **every new address is confirmed with a code** (sign-up, and changing the e-mail in
Réglages); a forgotten password also gets a code. All of it needs e-mails to go out, so start with SMTP.

**a. Gmail sending (SMTP)** — the Gmail account that sends the codes:
1. https://myaccount.google.com/security → turn on **2-Step Verification**.
2. https://myaccount.google.com/apppasswords → create an app password named `Supabase` → Google shows 16
   letters once. Copy them (spaces don't matter).
3. **Authentication → Emails → SMTP Settings** → Enable custom SMTP ✅: host `smtp.gmail.com`, port `465`,
   username = the full Gmail address, password = the 16 letters (never the account's own password), sender
   email = the same Gmail address, sender name `DebrJournya`. Save. Gmail sends up to ~500 e-mails a day.
4. Raise **Authentication → Rate Limits → emails sent per hour** (the default is very low) to e.g. 30.

When Gmail refuses, every request that sends an e-mail answers 500 and the auth logs show
`535 5.7.8 Username and Password not accepted`: the app password is wrong or was revoked.

**b. Settings** — **Authentication → Sign In / Providers → Email**:
- Enable Email provider ✅, **Confirm email ✅ (on)**, **Secure email change ❌ (off)** (on, Supabase also
  wants a second code from the old address, which the app doesn't ask for).
- **Email OTP length = 8** — must equal `Credentials.codeLength` in the app. Change both together.
- Save.

**c. Templates** — **Authentication → Emails → Templates**. The app asks for the code; it never opens links.
- **Confirm signup** — subject `Ton code DebrJournya : {{ .Token }}`, body:
  ```html
  <h2>Ton code DebrJournya</h2>
  <p>Entre ce code dans l'application pour confirmer ton adresse :</p>
  <p style="font-size:28px;font-weight:700;letter-spacing:6px">{{ .Token }}</p>
  <p>رمز التأكيد الخاص بك: <b>{{ .Token }}</b></p>
  ```
- **Change email address** — subject `Confirme ta nouvelle adresse : {{ .Token }}`, same body (the code is
  sent to the new address).
- **Reset password** — subject `Réinitialise ton mot de passe : {{ .Token }}`, same body with « pour choisir
  un nouveau mot de passe ».

**d. Redirect URL** — **Authentication → URL Configuration → Redirect URLs**: add
`com.debrjournya.debrjournya://login-callback` (Google sign-in comes back through it).

**e. Check** — sign up in the app with an address **never used before** (an address that has an account gets a
200 and no e-mail): the code arrives within a minute, typing it opens A6. In the auth logs: `/signup` 200,
then `/verify` 200. Then Réglages → E-mail → a new address → the code arrives there → Réglages shows it.

---

## 2. Google

### a. Google Cloud project
1. Go to https://console.cloud.google.com/ → project picker → **New project** → name `DebrJournya` → Create.
2. **APIs & Services → OAuth consent screen** (also called "Google Auth Platform → Branding"):
   - App name `DebrJournya`, support e-mail = your e-mail, logo optional.
   - Audience: **External**. While "Testing", only the test users you add can sign in → add your
     Gmail and your testers' Gmail under **Audience → Test users**.
   - Authorized domains: add `supabase.co`.
   - Scopes: `openid`, `.../auth/userinfo.email`, `.../auth/userinfo.profile` (defaults).
3. **APIs & Services → Credentials → Create credentials → OAuth client ID**:
   - Application type: **Web application** (yes, Web — the sign-in happens through Supabase's page).
   - Name: `DebrJournya Supabase`.
   - Authorized redirect URIs: `https://owqidxoazgcndjlcnano.supabase.co/auth/v1/callback`
   - Create → copy the **Client ID** and **Client secret**.

### b. Supabase
**Authentication → Sign In / Providers → Google**: Enable ✅, paste Client ID and Client secret, Save.

### c. Going public (later)
In the consent screen, **Publish app**. With only email/profile scopes Google doesn't need a long review.

---

## 3. Facebook (postponed — the button is hidden by `Features.facebookLogin = false` in
`lib/core/config/features.dart`; set it to `true` once the Meta app is set up)

### a. Meta developer app
1. Go to https://developers.facebook.com/ → log in → **My Apps → Create App**.
2. Use case: **Authenticate and request data from users with Facebook Login** → Next.
3. App name `DebrJournya`, contact e-mail → Create (confirm your password).
4. **Use cases → Facebook Login → Customize → Settings**:
   - Valid OAuth Redirect URIs: `https://owqidxoazgcndjlcnano.supabase.co/auth/v1/callback`
   - Save.
5. **Use cases → Facebook Login → Customize → Permissions**: make sure **email** and
   **public_profile** are added (click "Add" next to email).
6. **App settings → Basic**: copy the **App ID** and **App Secret** (click "Show").
   Also fill **Privacy Policy URL** (any page you control for now) and **Category** — needed to go Live.

### b. Supabase
**Authentication → Sign In / Providers → Facebook**: Enable ✅, Client ID = App ID, Secret = App
Secret, Save.

### c. Testers and going Live
- While the app is in **Development** mode, only people with a role on the app can sign in:
  **App roles → Roles → Add People** (as Testers) — they must accept the invite.
- To let everyone sign in: switch the app to **Live** (top of the dashboard). For `email` +
  `public_profile` no App Review is needed, but Meta asks for the privacy policy URL, an app icon and,
  for some accounts, business verification.

---

## 4. Check

From the repo (no secrets needed):
```bash
URL=https://owqidxoazgcndjlcnano.supabase.co
KEY=$(python3 -c "import json;print(json.load(open('env/dev.json'))['SUPABASE_PUBLISHABLE_KEY'])")
curl -s "$URL/auth/v1/settings" -H "apikey: $KEY"   # "external": email / google / facebook → true
```
Google and Facebook sign-in return to the app through the deep link, so test them on the Android
phone (`flutter run --dart-define-from-file=env/dev.json`), not on the Linux preview.
