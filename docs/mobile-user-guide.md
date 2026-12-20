# RDRPS Mobile Prototype — Quick User Guide

## Open a role workspace

Launch the app. The role navigation switches among Citizen, Admin, Supervisor, Repair Team, and Planner. On a narrow screen it appears at the bottom; on a wider screen it appears as a rail. The screens use sample records and are intended for prototype review.

## Citizen

The Home page shows your sample report activity and recent reports. Choose **Report road damage** to open the three-step report flow:

1. Select an area/sector and a road. Tap the illustrated map to place the location pin.
2. Describe the issue, select a severity, and optionally attach the sample photo preview through Camera or Gallery.
3. Review the details and choose **Submit report**.

The report appears under **My reports**. Use the status chips to filter reports, then open a report to see its details and timeline. Map, photo, and submission behavior are local previews in this prototype.

## Admin

The Verification queue lists reports awaiting review. Open **Review details** to adjust severity and safety risk, then save. Choose **Verify report** to move a report out of the pending queue. The Duplicate action asks before marking a report as a duplicate.

## Supervisor

The Prioritized queue lists verified work. Choose **Assign team**, select a repair crew and target date, then confirm. The Assigned work tab shows each crew and due date, including overdue work.

## Repair Team

Open a task and choose **Start work** to move it to In Progress. Add field notes and choose **Mark complete** when done. The completion dialog also offers a sample proof-photo attachment.

## Planner

The Area maintenance page shows report counts by area, high-priority hotspots, and open work by crew. Its values use the same in-memory operations sample queue as Admin, Supervisor, and Repair Team.

## Local development and review

From the repository root in PowerShell:

```powershell
$env:Path = "C:\Users\Ammar\flutter\bin;C:\Users\Ammar\Android\Sdk\platform-tools;$env:Path"
Set-Location .\mobile
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

For a debug APK after reviewing the screens:

```powershell
flutter build apk --debug
```

The APK is written to `mobile\build\app\outputs\flutter-apk\app-debug.apk`.
