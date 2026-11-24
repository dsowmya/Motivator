# Motivator (iOS 16+, SwiftUI, fully on-device)

Scheduled coaching notifications for: no added sugar, a 10 AM–8 PM eating window, a 5 AM wake-up, and a
20-minute morning walk. No account, no backend, no analytics, no network calls.

## Open it in Xcode

Option A (recommended): generate the project with XcodeGen
```
brew install xcodegen
cd Motivator && xcodegen generate
open Motivator.xcodeproj
```
Option B: in Xcode choose File > New > Project > iOS App (SwiftUI, name "Motivator", min iOS 16), delete the
template files, then drag the inner `Motivator/` folder in ("Create folder references" for `Resources/Gallery`,
groups for everything else).

Set your Team under Signing & Capabilities, then run on a device or simulator.
Settings > "Send a test notification" previews the look in 5 seconds.

## How notifications rotate

A repeating notification can only ever show one fixed text. Instead the app schedules the next **7 days** as
individual notifications (8 slots x 7 days = 56, under iOS's 64-pending limit) and tops the window up each
time the app opens or you change a setting. The message chosen for each slot/day is remembered, picked
least-recently-used, and can never equal the previous or next day's message for that slot.
**Open the app at least once a week** or the reminders run out.

## Schedule
5:00 wake-up · 6:00 walk · 10:00 Meal 1 · 14:00 Meal 2 · 15:45 craving support · 19:30 Meal 3 ·
20:15 craving support · 21:30 wind-down. Each can be toggled in Settings, as can each of the 9 topics.

## Editing messages
`Motivator/Resources/messages.json`: `{ id, slot, topic, body }`. Slots: wake, walk, meal1, meal2, craving1,
meal3, craving2, winddown. Topics: nutrition, calories, exercise, progress, junkfood, cravings, lifestyle,
tre, doomscroll. Add as many variants per slot as you like; more variants means longer gaps before wording repeats.

## Gallery images
The Gallery tab shows whatever images are in `Motivator/Resources/Gallery/` (bundled at build time). Until you
add some it shows movement-themed placeholder cards. Good royalty-free searches on Pexels / Unsplash:
"woman running back view", "yoga silhouette", "stretching sunrise", "kettlebell workout no face",
"walking trail morning", "hands lifting dumbbell". Prefer shots where the face is out of frame or turned away.
Both sites' licenses allow free use without attribution, but check each image's page. Optional captions:
`Gallery/captions.json` as `{ "run1.jpg": "Move because you can." }`.

## Private progress album
Photos are re-encoded as JPEG into Application Support with complete file protection (encrypted while the
phone is locked) and excluded from iCloud/iTunes backups. Deleting the app deletes them. They are never uploaded.
Milestone callouts appear at day 7, 14, 30, 60, 90, 180, 365 after your first "Before" photo.

## Health guardrails built in
- Craving messages always say real hunger = eat something nourishing; the window is "a rhythm, not a rule".
- Messages add (protein, fiber, water, movement) as much as they cut; no punishment or calorie targets.
- Eating check-in: if 3+ days in a week are logged as "ate less than I needed" or "anxious/guilty about food",
  Home shows a gentle note encouraging you to eat when hungry and to talk to a doctor or registered dietitian.

## Not yet done / caveats
- Written without access to Xcode or a Swift compiler, so please do a first build and tell me about any errors.
- The app icon slot is empty (add a 1024x1024 PNG to AppIcon).
- No Pexels/Unsplash API fetching, on purpose: it would need a network and an API key, against the offline/private goal.
