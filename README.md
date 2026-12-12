# E-sumbong– Resident Authentication Screens (Flutter UI prototype)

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

To deploy ownership rules after changes, sign into the Firebase CLI and run:

```powershell
npx.cmd firebase-tools login
npx.cmd firebase-tools deploy --only firestore:rules --project baryolink-9d2ed
```

Existing accounts and complaints are preserved. Unowned legacy root `complaints`
records remain admin-only until an administrator verifies ownership for migration.
Admin access requires a server-issued `admin` claim. Local attachment paths remain
device-local; cloud media uploads are separate.

## Validate account separation

```powershell
flutter test test/account_isolation_test.dart test/complaint_description_test.dart test/complaint_list_category_test.dart test/complaint_category_test.dart test/validators_test.dart
npx.cmd firebase-tools emulators:exec --project demo-e-sumbong-isolation --only auth,firestore "node test/firestore_isolation_emulator.mjs"
```

The security test uses only local emulators and disposable test identities. It
checks account switching, private reads and lists, forged writes, anonymous
requests, verification/status tampering, and access to the legacy shared data.

## Set up
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Replace before submitting
- `assets/images/baryolink_logo.png` – placeholder; export the real icon from Figma.
- `assets/images/barangay_seal.png` – placeholder; export the real seal from Figma.
- `lib/core/theme/app_colors.dart` – swap in exact Figma colors if they differ.
- `lib/core/theme/app_text_styles.dart` – font is Plus Jakarta Sans (google_fonts); edit `_base` to change.
- `lib/core/constants/app_strings.dart` – app name (`BaryoLink`).
- `lib/core/constants/policy_content.dart` – placeholder Terms/Privacy text.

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
Firebase console; this mobile change does not add an administrative review portal.
