# Hush app spec for Claude Code

Dec 23, 2026 · jake

Hush is a native iPhone app that blocks distracting apps the way Opal does, with unlock tasks, games and custom rules, open to anyone on the App Store at launch. This spec is the source of truth for the repo; export it as SPEC.md.

## Scope

The app is iPhone only at launch, written in native Swift and SwiftUI, and public on the App Store with sign-in for anyone.

- **Platform:** iOS 17 or later, iPhone. Xcode on a Mac, tested on a real iPhone (blocking doesn't run in the simulator).
- **Why native:** every core feature uses Apple's Screen Time frameworks (FamilyControls, ManagedSettings, DeviceActivity) and their app extensions, which exist only in Swift.
- **Companion website:** a separate Next.js project for accounts, focus history and the landing page. It's out of scope for this repo except for the API contract the app calls.
- **Name and look:** the app's own name, icon, colours and wording. It does the same jobs as Opal without copying Opal's design, since Apple rejects copycat apps.
- **Out of scope for v1:** Android, iPad layouts, friends and leaderboards, paid tiers.

## Design direction

Calm and minimal, dark mode first, with a small character you look after at the centre and short games as the way to unlock early.

- **Look:** dark mode first, muted colours, plenty of space, one accent colour and soft motion. The shield screen uses the same palette.
- **Character:** Hush, a sleepy fox on the home screen, in the spirit of Duolingo's mascot or a Tamagotchi. Focus time earns food, feeding keeps it happy and it grows through a few stages. It curls up and rests while you focus, and gets restless after missed days, never guilt-tripping.
- **Daily unlock:** each day starts with one free early unlock.
- **Breaking a block early:** allowed, but it takes effort and time. After the daily unlock, each early break needs an unlock game plus a wait that grows each time that day (for example 30 seconds, then 1 minute, then 2).
- **Unlock games:** a breathing exercise, short puzzles, small math equations and quick mini-games, each under about a minute.
- **Rewards:** streaks, with badges for streak milestones only (for example 3, 7, 30 and 100 days). Games don't earn badges.
- **Solo:** no friends, leaderboards or sharing.
- **Free at launch:** pricing waits until there are users, so v1 has no purchases.

## Name and character

The app is called **Hush**. Its character is a sleepy fox that curls up and rests when you put the phone down, and grows as focus time feeds it. Check the App Store and trademarks before launch.

## Architecture

One Xcode project holds the app, four Screen Time extensions and a shared Swift package, all reading the same rules through an app group.

**The app writes rules; the extensions read them and run the blocks**

```mermaid
flowchart LR
    App["<b>HushApp (SwiftUI)</b><br/>Screens, rules, sessions<br/>Unlock tasks and games<br/>Sign-in and API sync"]
    Storage["<b>App Group storage</b><br/>Groups and rules<br/>Unlock grants<br/>HushKit models"]
    Monitor["<b>ActivityMonitor</b><br/>Sets and lifts shields on time"]
    Config["<b>ShieldConfig</b><br/>Draws the block screen"]
    Action["<b>ShieldAction</b><br/>Handles the shield buttons"]
    Report["<b>ActivityReport</b><br/>Screen time charts in the app"]

    App -- writes --> Storage
    App -- registers schedules --> Monitor
    Storage --> Monitor
    Storage --> Config
    Storage --> Action
    App --> Report
    Action -- notification opens an unlock task --> App
```

The shield can't run tasks itself, so its button sends a notification back to the app, where the unlock task happens.

| Target | Kind | Job |
| --- | --- | --- |
| HushApp | iOS app (SwiftUI) | Screens, rules, sessions, unlock tasks, games, sign-in, API sync |
| ActivityMonitor | Device Activity Monitor extension | Turns shields on and off when a schedule starts or ends, when a limit is hit, and when a temporary unlock runs out |
| ShieldConfig | Shield Configuration extension | Draws the branded block screen (icon, title, message, colours, two buttons) |
| ShieldAction | Shield Action extension | Handles the shield's buttons; sends a local notification that opens the app to an unlock task |
| ActivityReport | Device Activity Report extension | Draws the screen time charts shown inside the app |
| HushKit | Local Swift package | Models, rule engine, shield helpers, app group storage, shared by every target |

- **Capabilities on every target:** Family Controls and the same App Group (for example `group.<bundle id>.shared`).
- **App only:** Sign in with Apple, and push notifications later.
- **How a block works:** the app saves a rule and registers a DeviceActivity schedule. The monitor applies the shield at the start, the shield screen shows when a blocked app opens, and the monitor lifts it at the end.

## Features

Launch covers blocking, schedules, the daily unlock, unlock games, the character, streaks and customization. Payments and widgets come later, and social features aren't planned.

### Launch

- [ ] **Screen Time permission:** onboarding that explains why, then asks with AuthorizationCenter (individual).
- [ ] **Pick what to block:** FamilyActivityPicker for apps, categories and websites, saved as named groups (Social, Games, News).
- [ ] **Focus sessions:** start now for a set length, with a countdown.
- [ ] **Schedules:** recurring sessions by day and time (weekday mornings, say).
- [ ] **Daily limits:** a time allowance per group, after which the group blocks until midnight.
- [ ] **Daily unlock:** one free early unlock each day.
- [ ] **Early breaks:** after the daily unlock, an unlock game plus a wait that grows each time that day, then a set number of minutes before the block returns.
- [ ] **Unlock games:** breathing exercise, short puzzles, small math equations and quick mini-games, each under about a minute.
- [ ] **Character:** fed with focus time, grows through stages, gets restless when neglected, and appears on the home screen and in the shield's message.
- [ ] **Streaks and badges:** a daily focus streak, with badges for streak milestones only.
- [ ] **Customization:** shield message, session lengths, which unlock games each rule allows, and how long the waits are.
- [ ] **Screen time view:** daily and weekly charts from the report extension.
- [ ] **Accounts:** Sign in with Apple, sync settings and history to the website's API, delete account in the app.

### Later

- Paid tier with StoreKit 2, once there are users
- Home Screen widgets showing the character
- Weekly report notifications
- Plan sessions on the website

## Data model and shared storage

The app writes rules and the extensions read them, so everything they share lives in the app group container, small and Codable.

| Model | Holds | Written by | Read by |
| --- | --- | --- | --- |
| BlockGroup | Name, FamilyActivitySelection (app, category and web tokens) | App | Monitor, ShieldConfig |
| Rule | Group, kind (session, schedule, limit), days and times, allowed unlock games, wait lengths | App | Monitor, ShieldAction |
| Session | Rule, start, planned end, actual end, early breaks used | App, Monitor | App, sync |
| DailyBudget | Date, free unlock used, early breaks so far (sets the next wait) | App | App, ShieldConfig |
| UnlockGrant | Group, expires at | App | Monitor |
| Companion | Stage, food, mood, last fed | App | App, ShieldConfig |
| Progress | Current and longest streak, streak badges | App | App, sync |

- **Storage:** SwiftData in the app for history; JSON files or `UserDefaults(suiteName:)` in the app group for what extensions read, since extensions should stay light.
- **Named ManagedSettingsStore per group,** so one group's shield can lift without touching another.
- **DeviceActivityName per rule,** so the monitor knows which rule fired.
- **Sync:** the app posts sessions and progress to the website's API; tokens never leave the phone.

## Apple's limits

The Screen Time APIs give real blocking, but Apple keeps the user in charge of their phone, and the design has to work inside that.

- **The user can always leave:** they can turn off the Screen Time permission or delete the app in Settings. A block is a commitment, not a lock.
- **The shield is a template:** it takes text, an icon, colours and two buttons. Games and unlock tasks can't run on it, so its button sends a notification that opens the app, where the task happens.
- **Picks are tokens:** the app never learns which apps were chosen by name. It can only show their names and icons on screen with `Label(token)`.
- **Screen time stays on the phone:** usage numbers can only be drawn inside the report extension and can't be sent anywhere, so the website shows focus sessions, not per-app usage.
- **Some apps can't be blocked:** Phone and a few other Apple apps stay open.
- **Extensions are small:** they get very little memory and short run time, so keep their code to reading rules and setting shields.
- **Real device only:** blocking and the picker need a physical iPhone, not the simulator.

## Milestones

Build the riskiest part first: real blocking on a real iPhone, then everything that sits on it. Each milestone is done when its check passes on device.

1. **M0 Project setup:** Xcode project, five targets, HushKit package, Family Controls and App Group on every target. Done when it builds and installs on the iPhone.
2. **M1 Block one group:** permission prompt, FamilyActivityPicker, a button that shields and unshields the selection. Done when a picked app shows the shield and opens again after the button.
3. **M2 Sessions and schedules:** timed sessions and recurring schedules through DeviceActivityCenter and the monitor. Done when a session ends on time with the app closed.
4. **M3 Branded shield:** shield configuration and action extensions in the dark palette. Done when the block screen shows your look and its button sends the unlock notification.
5. **M4 Daily unlock and early breaks:** DailyBudget, the free daily unlock, growing waits, and UnlockGrant lifting the shield for N minutes before the monitor puts it back. Done when an unlocked app blocks again on time.
6. **M5 Unlock games:** breathing, one puzzle, math equations, one mini-game, behind one shared protocol so more can be added.
7. **M6 Limits:** daily allowances with event thresholds. Done when a limit blocks at its threshold.
8. **M7 Character, streaks and badges:** companion stages, feeding from focus time, streak badges, plus the report extension charts.
9. **M8 Accounts and sync:** Sign in with Apple, website API sync, in-app account deletion.
10. **M9 Release:** onboarding polish, privacy policy, TestFlight, distribution entitlement, App Review.

## Entitlements and App Store steps

Testing on your own iPhone works with the paid developer account; shipping waits on Apple approving the Family Controls distribution entitlement, so request it as soon as the bundle IDs exist.

- [ ] Join the Apple Developer Program (the yearly license).
- [ ] Register the app ID and one ID per extension, each with Family Controls and the App Group.
- [ ] Request the Family Controls (Distribution) entitlement from Apple for the app and every extension.
- [ ] Write a privacy policy and fill in the App Store privacy details (what the app collects, what syncs to the website).
- [ ] Offer Sign in with Apple if any other outside sign-in is offered, and let people delete their account in the app.
- [ ] Explain in App Review notes that the app uses Screen Time to block apps the user chooses for themselves.
- [ ] TestFlight beta, then submit for review.

## Repo layout and conventions

Keep the project file small and the logic in HushKit, so Claude Code can change and test it without touching Xcode settings.

```
/
├── SPEC.md               this document
├── CLAUDE.md             short rules for Claude Code
├── project.yml           XcodeGen definition of all targets
├── HushApp/              SwiftUI app
├── Extensions/
│   ├── ActivityMonitor/
│   ├── ShieldConfig/
│   ├── ShieldAction/
│   └── ActivityReport/
└── Packages/HushKit/     models, rule engine, storage, tests
```

- **Project file:** generate the .xcodeproj with XcodeGen from project.yml, and keep the .xcodeproj out of git, so targets and capabilities change in text.
- **Builds:** `xcodebuild` from the command line; tests run with `swift test` inside HushKit, since the Screen Time APIs can't be tested in the simulator.
- **Placeholders:** bundle ID prefix, team ID and app group name live in one config file, filled in once the developer account is set up.
- **Swift:** Swift 6, SwiftUI, Observation, async/await; no third-party dependencies unless asked.
- **Each milestone** ends with a commit and a short checklist of what to test by hand on the iPhone.
