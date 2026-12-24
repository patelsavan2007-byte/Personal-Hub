# Personal Hub

Android-only Flutter application backed by Firebase Auth and Cloud Firestore with offline persistence.

## Navigation

Home shows six full-width rows in this order — Habits, Money, To-do, Friends, Reminders and Notes. Back returns to Home. Press Back twice within two seconds on Home to exit. Use the sliders to reorder the six rows or hide previews. More contains account settings, import and export, and app information.

## Features

- Authentication: Google Sign-In or anonymous guest mode with in-place Google account linking.
- Habits: Compact table tracking (5 or 7 days), yes/no and measurable habits, recency-weighted score, line/bar charts, calendar grid, best streaks, and frequency matrix.
- Money: Track monthly spending by Cash and UPI, review category breakdowns and customize expense categories.
- To-do supports details, due dates, stars, search, completion, reopening and undo after deletion. Tasks are stored as a separate document kind in the notes collection. Full JSON backups include them and CSV export provides a separate tasks file.
- Friends is available on Home and in Money. Choose **To collect** when someone owes you, **To pay** when you owe someone, and **Settle up** when money changes hands. For a bill you paid, select **Split bill**, enter the total and pick the other people. The app includes you, puts any rounding remainder on your share and records the other shares in Friends. Log your own share separately in Money.
- Notes: Flat list and bordered grid views, checklist mode, strip colors, pin/archive, and debounced autosave.
- Reminders: Notification, ringtone, and alarm modes, device sound picker and preview via native Android MethodChannel, weekly/daily repeat, and permission helper screen.
- Import and export: Full JSON backup/restore (Merge or Replace), per-dataset CSV export (single CSV or ZIP), CSV import with preview, column mapping, dry-run validation, and templates.

## Project Structure

```text
lib/
  main.dart
  app.dart
  router.dart
  core/
    constants/
    errors/
    services/
    theme/
    utils/
    widgets/
  features/
    auth/
    friends/
    habits/
    home/
    import_export/
    migration/
    money/
    more/
    notes/
    reminders/
    settings/
```

## Setup and Commands (Windows PowerShell)

```powershell
cd C:\AProjects\MOBILEAPP\personal_hub
flutter pub get
flutter analyze
flutter test
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
flutter build apk --debug
```

## Security Rules

Deploy `firestore.rules` in Firebase Console under Firestore Database > Rules > Publish. Rules restrict every read and write under `users/{uid}` to the authenticated owner and enforce field types, enum values, positive integer `amountPaise`, and string length caps.
