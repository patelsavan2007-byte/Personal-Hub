# Architecture

## Layering

Every feature follows a one-way flow:

`Screen -> Riverpod Provider / Controller -> Repository -> Cloud Firestore`

Firestore snapshot streams push updates back up through Riverpod `StreamProvider` instances, keeping screens reactive and offline-capable.

## Pure Domain Logic

Business rules live in `domain/` with no Flutter or Firebase dependencies so they run cleanly under `flutter test`:

- `core/utils/money_helpers.dart`: integer paise formatting (`en_IN`, two decimals) and zero-float parsing.
- `core/utils/csv_codec.dart`: RFC 4180 CSV encoder/decoder with UTF-8 BOM and formula-injection escaping.
- `features/money/domain/amount_calculator.dart`: BigInt rational expression evaluator with operator precedence and half-up rounding to paise.
- `features/money/domain/money_calculator.dart`: account balances, transfers, monthly summaries, largest-remainder category percentages, and budget health checks.
- `features/habits/domain/habit_streak.dart`: scheduled-day streak calculation skipping non-scheduled and skipped days.
- `features/habits/domain/habit_stats.dart`: recency-weighted 30-scheduled-day score, month/year deltas, chart series, and frequency matrix.
- `features/friends/domain/friend_calculator.dart`: net balance, running balances, settlement validation, and CSV statement export.
- `features/reminders/domain/reminder_scheduler_math.dart`: stable notification IDs and next fire time calculation for none, daily, and weekly repeat.
- `features/import_export/domain/backup_codec.dart`: JSON schema v2 export/import and v1-to-v2 upgrade mapping.
- `features/import_export/domain/csv_import_export.dart`: per-collection CSV export, auto column mapping, date parsing, and dry-run validation.

## Schema Migration (v1 to v2)

`SchemaV2Migrator.migrateToV2(uid)` runs idempotently after login and writes `schemaVersion: 2` last after ensuring default accounts, mapping legacy transaction category names to IDs, normalizing habit fields, setting friend `lastActivityAt`, setting note `archived: false`, and filling reminder defaults.

## Reminders and Audio on Android

`MainActivity.kt` exposes `MethodChannel("com.savan.personal_hub/sound")` for `RingtoneManager.ACTION_RINGTONE_PICKER`, native `MediaPlayer` preview with proper `AudioAttributes` usage flags, and copying picked `content://` URIs into app-private files for the `alarm` plugin (which only reads file paths and asset paths). Notification and ringtone reminders bind picked URIs to deterministic Android notification channels derived from `(kind, soundUri)`.
