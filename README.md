# BaryoLink – Resident Authentication Screens (Flutter UI prototype)

Login, Create Account and Forgot Password screens. Simulated only: no backend,
no SMS/OTP, no stored passwords.

## Set up
```bash
flutter create --project-name baryolink_auth baryolink_auth
cd baryolink_auth
# copy lib/, assets/, test/validators_test.dart and pubspec.yaml from this zip over the new project
rm test/widget_test.dart      # default counter test no longer applies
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
- google_fonts downloads the font at runtime. For release builds on Android add
  `<uses-permission android:name="android.permission.INTERNET"/>` to
  `android/app/src/main/AndroidManifest.xml`, or bundle the font files instead.
- To connect a backend, implement `AuthService` (`lib/services/auth_service.dart`)
  and pass it to the screens in place of `MockAuthService`.
