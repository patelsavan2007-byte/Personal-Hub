# Release Checklist

Complete every item below before distributing a public release build.

## Legal and Contact

- [ ] Replace `[CONTACT EMAIL]` in `privacy_policy_screen.dart` and `terms_screen.dart` with a real monitored support email.
- [ ] Replace `[GOVERNING LAW]` in `terms_screen.dart` with the applicable jurisdiction.
- [ ] Host Privacy Policy and Terms at public HTTPS URLs on a domain you control (configure DNS and TLS).
- [ ] Update the Play Console Data Safety form to match Firestore collections and Authentication providers.

## Firebase and Security

- [ ] Publish `firestore.rules` in Firebase Console (do not leave test mode enabled).
- [ ] Confirm Anonymous Auth is enabled if guest mode remains enabled.
- [ ] Register release keystore SHA-1 and SHA-256 fingerprints in Firebase Console for Google Sign-In.
- [ ] Create any composite Firestore indexes requested in Logcat or Firebase Console links.
- [ ] Verify backup/export and delete-account flows on a test Google account.

## Build and Signing

- [ ] Generate a private upload keystore outside the repository and configure `key.properties` (git-ignored).
- [ ] Update `version:` in `pubspec.yaml` and confirm `applicationId` is `com.savan.personal_hub`.
- [ ] Run `flutter analyze` and confirm zero errors.
- [ ] Run `flutter test` and confirm all tests pass.
- [ ] Build signed release AAB/APK with Android Studio JBR (`JAVA_HOME`).
- [ ] Test on a physical Android phone: fresh install, login, offline write and sync, reminder delivery after reboot, alarm with screen locked.
