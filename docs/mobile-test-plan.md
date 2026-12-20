# RDRPS Mobile Frontend Test Plan

This plan covers the current Flutter mock-data prototype. It verifies navigation, responsive layouts, local form state, and role workflows. It does not verify an API, authentication, database, GPS, camera, photo storage, or live maps.

## Automated widget checks

Run from `mobile/`:

```powershell
flutter test
```

`test/widget_test.dart` currently checks:

1. The citizen dashboard renders at a phone-sized viewport.
2. The report wizard opens and displays area, road, and map preview controls.
3. The Admin and Planner roles open their respective operations dashboards at a wider viewport.

## Manual Android test cases

| ID | Flow | Steps | Expected result |
| --- | --- | --- | --- |
| MOB-01 | Role navigation | Open the app; switch between Citizen, Admin, Supervisor, Repair Team, and Planner using the navigation rail or bottom navigation. | Correct role workspace appears; navigation remains usable on the phone viewport. |
| MOB-02 | Citizen report location | Citizen → **Report road damage** → choose an area and a road → tap the map to place a pin → Continue. | Road choices correspond to the chosen area; map pin appears; wizard advances. |
| MOB-03 | Citizen report details | Enter a description of at least 10 characters; choose severity; attach a sample photo from Camera or Gallery. | Validation blocks a short description; selected severity and sample photo appear in the review. |
| MOB-04 | Submit and inspect report | Complete the wizard → Submit report → open **My reports** → open the new report. | A local report with a generated preview ID appears; details and status timeline render. |
| MOB-05 | Report list filters | Switch among All, Submitted, In Progress, and Completed. | Only matching reports are shown; empty state is readable where applicable. |
| MOB-06 | Admin verification | Admin → Review details → adjust severity/risk → Save review → Verify report. | Report leaves the pending queue and displays as verified in subsequent operations views. |
| MOB-07 | Supervisor assignment | Supervisor → Prioritized queue → Assign team → choose team and target date → Assign. | Report appears in Assigned work with the selected crew and target date. |
| MOB-08 | Crew progress | Repair Team → Start work → add notes → Mark complete with notes and optional sample proof photo. | Status advances through In Progress to Completed; completed task leaves the open task list. |
| MOB-09 | Planner summary | Planner → inspect area bars, hotspots, and team workload after role actions. | Summary reflects the shared in-memory operations queue. |
| MOB-10 | Scrolling and dialogs | Scroll each dashboard and list; open and dismiss selection dialogs, review dialog, date picker, help sheet, and notification sheet. | Content remains reachable; dialogs can be cancelled or saved without overflow. |

## Device and accessibility review

- Test on the primary Android phone in portrait. Also check landscape if the device supports it.
- Check that long road names and report IDs wrap or truncate without covering actions.
- Verify scroll access to bottom actions and that keyboard entry does not obscure the active field.
- Check active navigation and status labels using shape/text as well as color.
- Confirm touch controls remain practical to tap and dialogs can be dismissed using system back.

## Current prototype limitations

- The map is an illustrated local preview; pin taps only change local screen state.
- Camera/gallery actions attach a sample placeholder and do not request Android permissions.
- Report, assignment, and status changes live in process memory and reset when the app restarts.
- No authentication, server, data persistence, push notification, or real support action is connected.
