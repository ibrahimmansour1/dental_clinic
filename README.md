# Dental Clinic — Flutter app (Clean Architecture + Riverpod)

Offline-first dental practice app, a 1:1 port of the HTML prototype (`docs/prototype/index.html`, spec in `docs/SPEC.md`):
patients, tooth chart (adult/child, multi-select), cases with per-type stages, sessions (time, payment, materials, next
appointment), canals, X-rays/photos, complications, final photos + portfolio PDF, case PDF report, Today screen
(reschedule / call / WhatsApp), cases log, statistics (clinic / month / ads / my share / lab), languages ar / en / mix,
56 themes, admin panel (default password `12345`).

## Architecture

```
lib/
  core/          constants (clinical ids, steps, default lists), l10n (ar/en/mix), theme (56 skins → AppColors), date utils
  domain/
    entities/    Patient, DentalCase, Session, Canal, CaseEvent, Campaign, Portfolio, AppSettings, ClinicData (immutable)
    logic/       pure rules: teeth, stages, finance, appointments, photo holders
    repositories/ ClinicRepository + SyncGateway interfaces
    usecases/    ClinicRules — every data mutation as a pure function (ClinicData in → ClinicData out)
  data/
    datasources/ LocalDb (SQLite entity store + dirty/tombstone outbox), MediaStore (photos on disk)
    repositories/ ClinicRepositoryImpl, FakeSyncGateway
    services/    images (camera/gallery), contacts (call/WhatsApp), PDF
    seed/        demo data
  presentation/
    providers/   Riverpod: ClinicController (AsyncNotifier<ClinicData>), SyncController, l10n, settings, admin lock
    shell/       tab shell (one Navigator per tab), page frame, sync chip, navigation helpers
    features/    today, patients, patient, case_detail, cases_log, report, portfolio, stats (+ campaign), settings, admin
    sheets/      bottom sheets (patient form, medical, new case, session, event, campaign, ...)
    widgets/     shared UI (cards, chips, inputs, tooth chart, photo grid/viewer, pickers)
  main.dart      composition root (opens DB + media store, overrides repository providers)
```

Dependency rule: `presentation → domain ← data`. Widgets never touch SQLite. The controller applies a `ClinicRules`
function, then persists **only** the entities whose identity changed (`commit`), so each save is cheap and every
change lands in the outbox.

### Offline & sync
Everything is written locally first. Each write sets `dirty = 1`, and deletes are tombstones, so that table *is* the upload queue.
`SyncController` watches connectivity (plus the "try offline mode" switch) and pushes through `SyncGateway`.
For now `FakeSyncGateway` acts as the server. To connect a real backend, implement `SyncGateway.push` and
override `syncGatewayProvider` in `main.dart`. No UI changes are needed.

## Build & test
```bash
flutter pub get
flutter analyze && flutter test
flutter run
flutter build apk --release        # -> build/app/outputs/flutter-apk/app-release.apk
```
Note: `pubspec.yaml` pins `image: 4.10.1` in `dependency_overrides`. That's because `pdf 3.12` (the newest version that works on Dart 3.10)
needs `archive <4.1`, and `image ≥4.11` doesn't compile against it. You can remove the override after upgrading Flutter/Dart.

Release builds are signed with the debug key. Add your own keystore in `android/app/build.gradle.kts` before
publishing to Play.
