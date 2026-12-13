# Team setup: resident app

This repository is the resident Flutter app. The personnel folder is a separate Git repository and is intentionally excluded here. Push and clone each repository separately. Keep pubspec.yaml and pubspec.lock committed together; use the SDK version required below and do not run pub upgrade as part of onboarding.

Use Flutter 3.47.0 or newer with Dart 3.14.0 or newer (the constraints in pubspec.yaml). In CMD, from this repository:

```cmd
copy .env.example .env
flutter pub get
flutter run
```

Copy the template only on first setup; do not overwrite an existing local .env. The .env file must exist because Flutter bundles it as an asset. It contains public configuration only. Leave OLLAMA_API_URL empty to run without local AI. To enable AI, use your own laptop LAN IP for a physical phone or 10.0.2.2 for an Android emulator, then follow the Ollama instructions below. Restart/rebuild the app after changing this file. Residents do not need a personnel server URL.

Use the team's existing Firebase project and Android application configuration. Do not create a different Firebase project for each teammate. The project maintainer must publish the current firestore.rules and storage.rules in Firebase Console before testing messages, verification, petitions, or evidence playback. Firebase client configuration is not a service-account credential; never add service-account private keys or personnel passwords to this app.

The personnel app has its own README and .env.example. Its integration password must be shared privately. Local personnel accounts and SQLite data are not included in Git; teammates register their own personnel accounts. All personnel accounts can review resident verification submissions.

Flutter dependency resolution and an Android debug build have been verified with the current workspace SDK. Keep pubspec.yaml and pubspec.lock committed together when onboarding a clean clone.

---

# E-Sumbong Resident App (Flutter)

Flutter resident portal with Firebase Authentication and account-scoped Firestore
profiles and complaints. Each account uses `users/{uid}` and
`users/{uid}/complaints/{referenceNumber}`. New accounts start with no complaints.

## Registration and Firebase setup

Registration uses a mobile number and password directly. After accepting the
terms and pressing **Create Account**, the account is created and the user returns
to Login. There is no SMS code, phone ownership verification, or SMS billing
requirement. Firebase Email/Password Authentication remains enabled in project
`baryolink-9d2ed`. Phone Authentication and the development test codes are disabled.

A normalized Philippine mobile number maps to an internal
`639...@residents.e-sumbong.invalid` login identifier. Firebase prevents duplicate
identifiers, so the app cannot register the same number twice. This is not a real
email address and does not prove ownership of the phone number. Names may repeat.
Passwords are managed by Firebase Authentication and never stored in preferences.
Password recovery currently directs users to the barangay office.

Each account has its own `users/{uid}` profile and `users/{uid}/complaints` data.
Profile caches, language settings, drafts, evidence folders and report exports are
keyed by UID. New accounts start with no complaints. Profile creation rules match
the phone-based login identifier and prevent residents from granting themselves
phone/residency verification or admin status. Login phone numbers are read-only
in profile editing so they stay consistent with the authentication identifier.

When Firestore rules change, publish `firestore.rules` in Firebase Console →
Firestore Database → Rules.

Existing accounts and complaints are preserved. Unowned legacy root `complaints`
records remain admin-only until an administrator verifies ownership for migration.
Admin access uses a server-issued `admin` claim or the dedicated personnel
integration Firebase account. The personnel app's staff accounts remain local;
the server uses its Firebase integration account only when reading or updating
complaints. Resident attachment paths remain device-local for previews, while
submitted evidence is also uploaded to an account-scoped Firebase Storage folder
for authorized personnel access.

## Resident features and current boundaries

- Residents can submit and track account-owned complaints, filter and search
  reports, view report details, and export a personal monthly CSV summary that
  includes case details and status totals.
- The complaint list now listens to Firestore changes while the dashboard is
  open, so staff status updates appear without reopening the app.
- Complaint submissions are confirmed only after Firestore accepts the write.
  The completed submission remains saved as a local draft until Firestore accepts
  it, so a failed submission can be restored and retried with the same reference
  number. Retrying therefore updates the same Firestore report instead of creating
  a duplicate. Residents can add captions to evidence. Submitted evidence is
  uploaded to the complaint's private Firebase Storage folder.
- Residents can submit private residency verification requests. Staff review
  those requests in the separate web app; the mobile app shows request status.
- Notifications show the resident's current complaint statuses and residency
  verification status. Complaint and verification preferences filter those
  in-app entries, and read markers persist on that device per account. Barangay
  announcements, reminders, push, and email delivery are not configured here.
- Complaint drafts remain device-local and are scoped to the signed-in account;
  evidence is uploaded when the complaint is submitted. Firestore's mobile offline
  queue can sync a pending write after reconnection; if the app times out before
  receiving confirmation, the saved draft can be retried with the same reference.
  There is no separate background upload queue or cross-device draft sync.
- Incident locations use an interactive OpenStreetMap map with a movable pin,
  manual address search, reverse address lookup, and optional current GPS
  location. GPS denial falls back to manual map pinning and address entry.
- The guided complaint assistant works without an AI server, with local category
  matching, follow-up questions for missing details, editable answer review, and
  a map button during the location question. When configured, it can also use a
  local Ollama model with recent chat context to acknowledge answers and extract
  explicitly stated details. Each request includes the latest 12 chat messages
  and collected report fields. The app reviews the draft before submission and
  leaves unknown details blank.
  Dynamic translation uses Google
  Translate only when `GOOGLE_TRANSLATE_API_KEY` is supplied at build time.
- Speech-to-text chooses English, Filipino/Tagalog, or Cebuano from the selected
  app language when that locale is available from the device speech service. If
  it is unavailable, the app uses the device default and explains the fallback.
  Recognition accuracy depends on the installed speech service and device.
- Residents can dictate complaint text and record, replay, caption, or replace a
  voice note alongside photo and video evidence. Submitted evidence is uploaded
  to the complaint's private Firebase Storage folder for authorized personnel.
- Self-service password recovery is unavailable because the login identifier is
  not a real email and phone ownership verification is disabled. Residents must
  contact the barangay office for recovery.

## Local personnel showcase

The Flutter app can show staff history, exchange case messages, and send
follow-up, withdrawal, mediation, or (for resolved cases) reopening requests
directly through Firestore. An approved reopening request returns the case to
Under Review and adds history entries instead of erasing the earlier outcome.
Residents append messages and requests to their own complaint record; the staff
app combines them with staff replies and decisions in `personnel` metadata. The
resident's complaint stream updates live, while the personnel page refreshes its
Firestore data every 10 seconds. Personnel can add checklist items and reopen
completed ones. Residents mark items complete through an owner-scoped Firestore
completion marker. Publish the updated workspace `firestore.rules` for these
resident writes to be accepted.

Run the personnel app in another terminal from `E-sumbong-Personnel` using its
README setup. Personnel staff accounts stay in local SQLite. The personnel server
uses the dedicated Firebase Authentication account described in the personnel
README to access shared Firestore complaints; without it configured, the app falls
back to local SQLite. Resident messaging and follow-up requests do not need the
personnel server or a `PERSONNEL_API_URL` setting in the mobile app. Android
permits local HTTP for this showcase; use HTTPS before any real deployment.

The map uses OpenStreetMap raster tiles. Residents can tap the map, use GPS, or
search an address and select one of up to five nearby Photon results biased toward
Valencia City. Nominatim is used for reverse lookup after a pin is placed. Search
is submitted explicitly; it does not send a request for each keystroke. Search
results depend on OpenStreetMap address coverage, so a purok without mapped data
may not appear. Map tiles, Photon, and Nominatim are community services with
availability limits; use an approved provider or self-hosted service if usage
grows. Map tiles display OpenStreetMap attribution.

### Optional local guided-assistant AI

The AI option uses Ollama with the open-weight Qwen3.5 2B model. The model runs
on the computer hosting Ollama, with no paid AI API key. Its download is about
2.7–3.1 GB and speed depends on the computer. The app sends report details only
to the configured local model server. Without the URL below, the built-in guided
flow remains available.

1. Install [Ollama for Windows](https://ollama.com/download/windows) and download
   the model with `ollama pull qwen3.5:2b`.
2. Set the Ollama bind and app URL in the root `.env` file:

   ```dotenv
   OLLAMA_HOST=0.0.0.0:11434
   OLLAMA_API_URL=http://<computer-lan-ip>:11434/api/chat
   OLLAMA_MODEL=qwen3.5:2b
   ```

   For the Android emulator, set `OLLAMA_API_URL` to
   `http://10.0.2.2:11434/api/chat`. For a physical phone, use the computer's
   LAN IP. Close the Ollama tray app, open CMD in the project folder, then run:

   ```cmd
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\start-ollama.ps1"
   ```

   This bypass applies only to the PowerShell process started by that command;
   it does not change the system execution policy. Leave the window open while
   using the app.

3. Run the resident app normally with `flutter run`. It loads `.env` at startup;
   the file is also bundled as public configuration, so do not put keys or
   passwords in it. Keep Ollama on a trusted local demo network; its API does
   not require sign-in. Ollama's
   [structured output](https://ollama.com/blog/structured-outputs) support keeps
   model replies and extracted fields predictable. See the
   [Qwen3.5 model page](https://ollama.com/library/qwen3.5) for model sizes and
   availability. The app sends up to four recent chat messages, limits generated
   output to 128 tokens, disables model reasoning, and keeps the model loaded for
   10 minutes after a reply. The guided flow shows “Thinking…” while waiting and
   falls back to its built-in questions if Ollama does not answer within 20
   seconds. This bounds the app's waiting time; it does not guarantee that the
   laptop can generate an AI answer within 20 seconds. Timed-out connections
   are closed so later answers do not accumulate pending HTTP requests.

## Validate account separation

```powershell
flutter test test/account_isolation_test.dart test/complaint_description_test.dart test/complaint_list_category_test.dart test/complaint_category_test.dart test/validators_test.dart
npx.cmd firebase-tools emulators:exec --project demo-e-sumbong-isolation --only auth,firestore "node test/firestore_isolation_emulator.mjs"
```

The security test uses only local emulators and disposable test identities. It
checks account switching, private reads and lists, forged writes, anonymous
requests, verification/status tampering, and access to the legacy shared data.

## Set up

Use Flutter 3.47.0 or newer (Dart 3.14.0 or newer), then run:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

After adding or changing Flutter packages, `flutter pub get` updates
`pubspec.lock` for the installed Flutter/Dart SDK.

## Replace before submitting
- `assets/images/baryolink_logo.png` – replace with the approved app icon.
- `assets/images/barangay_seal.png` – replace with the approved barangay seal.
- `lib/core/theme/app_colors.dart` – swap in exact Figma colors if they differ.
- `lib/core/theme/app_text_styles.dart` – font is Plus Jakarta Sans (google_fonts); edit `_base` to change.
- `lib/core/constants/app_strings.dart` – app name (`BaryoLink`).
- `lib/core/constants/policy_content.dart` – have barangay reviewers approve or
  replace the draft Terms/Privacy text before resident data is collected.

## Notes
- google_fonts downloads the font at runtime. Internet access is declared for
  Firebase and font loading; bundle fonts for offline release startup if needed.
- `ResidentAuthService` implements the account boundary in
  `lib/services/auth_service.dart`. Its Firebase dependencies can be injected for tests.

## Residency ID verification

Verify Account collects full name, contact number and complete residential
address, followed by an ID photo from the camera or gallery. Purok and length of
residence are omitted from this flow. The selected photo is resized to a maximum
of 1600 pixels, supports JPG/PNG and must be at most 700,000 bytes after resizing.

Submitting saves the image as a Firestore Blob with the request details at
`users/{uid}/verificationRequests/current`. The image is included in the private
request rather than a public download URL. This size limit keeps the request
within Firestore's document limit and avoids a separate cloud-storage dependency.

Requests start as **Pending Review**. Only the owner and server-authorized admins
can read them. Residents cannot approve requests or change their verified profile
status. A pending request cannot be overwritten; a rejected request can be replaced
with corrected information and a new image. Authorized barangay staff still need
to review the ID/address and update verification through their admin system or
the personnel portal. All signed-in personnel accounts can review submissions.

Resident notifications show a red unread-count badge on the dashboard bell, using saved read IDs for the signed-in resident. Opening a notification or marking all read updates the count. All existing and newly registered personnel accounts can review resident verification submissions.

## Nearby complaints and shared locations

The dashboard opens nearby public complaints within 5 km of an area chosen with the shared map/GPS picker. The showcase feed considers the latest 200 public posts. Residents explicitly share a public title and summary from their complaint details; private resident details, evidence and messages are not published. Public coordinates are rounded to two decimal places. Petition support is one per signed-in resident, enforced by an atomic Firestore transaction and rules. Support expresses community interest and does not automatically change staff priority. Publish the updated firestore.rules before using this feature. Existing private complaints are not automatically shared.

Signup, profile editing, residency verification, complaint submission and nearby browsing reuse the same map/GPS/search picker. Address fields remain editable for house/purok details.

Ollama now warms its model separately with a three-minute loading allowance when guided assistance opens. Answer calls use a 20-second deadline; while the model warms, built-in questions continue immediately. Simple negative/unknown answers skip the model. The supplied log showed HTTP 499 caused by canceling cold model loading at five seconds, with GPU memory pressure also reported. Model generation speed remains hardware-dependent.

The deprecated Flutter dropdown value argument was replaced with initialValue. Dependency upgrades require a working Flutter SDK to resolve and regenerate pubspec.lock; the current environment has no flutter command, so dependency versions and lockfile were kept together unchanged.
