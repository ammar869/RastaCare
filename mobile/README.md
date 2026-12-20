# RDRPS Mobile Prototype

Flutter frontend for the Road Damage Reporting and Repair Prioritization System. The current prototype includes Citizen reporting and tracking, Admin triage, Supervisor dispatch, Repair Team tasks, and Planner summaries. It uses local sample data and the Stone/Graphite/Lime brand palette.

## Run locally

From the repository root in PowerShell:

```powershell
$env:Path = "C:\Users\Ammar\flutter\bin;C:\Users\Ammar\Android\Sdk\platform-tools;$env:Path"
Set-Location .\mobile
flutter pub get
flutter run
```

## Verify

```powershell
dart format lib test
flutter analyze
flutter test
```

Build a debug APK with `flutter build apk --debug`. The output is `build\app\outputs\flutter-apk\app-debug.apk` when run from this directory.

## Prototype notes

All reports, assignments, and status changes use in-memory mock data. The location map and photo picker are visual previews. No real login, GPS, camera/gallery access, backend, or persistence is connected.

See [the mobile user guide](../docs/mobile-user-guide.md) and [mobile test plan](../docs/mobile-test-plan.md) for role workflows and review steps.
