# Hush

Native iPhone app (Swift 6, SwiftUI, iOS 17+) that blocks distracting apps with
Apple's FamilyControls, ManagedSettings and DeviceActivity frameworks.
**SPEC.md is the source of truth**: scope, design, data model and milestones M0–M9.

## Commands

```sh
# Regenerate the Xcode project. Run after editing project.yml or
# Config.xcconfig, and after adding, moving or deleting any file.
xcodegen generate

# Build all five targets and HushKit (no signing needed for the simulator).
xcodebuild -project Hush.xcodeproj -scheme HushApp \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build

# Unit tests. They run on the Mac, not in the simulator.
cd Packages/HushKit && swift test
```

Blocking does nothing in the simulator. Anything that shields an app has to be
checked by hand on a real iPhone, with a paid developer team and real values in
`Config.xcconfig`. The checks for each milestone are in `TESTING.md`.

If `xcodebuild` says it "requires Xcode", only the Command Line Tools are
installed. Then `swift test` also needs
`-Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing`,
and the app targets can't be built at all until Xcode is installed.

## Layout

```
SPEC.md               the spec
TESTING.md            what to check by hand on the iPhone, per milestone
Config.xcconfig       bundle ID prefix, team ID, app group: the only place they live
project.yml           XcodeGen definition of every target, Info.plist and entitlement
HushApp/              SwiftUI app: screens and design only
Extensions/           ActivityMonitor, ShieldConfig, ShieldAction, ActivityReport
Packages/HushKit/     models, rules, storage, shield helpers, and the tests
```

## Conventions

- **Generated files stay out of git:** `Hush.xcodeproj`, every `Info.plist` and
  every `.entitlements` file come from `project.yml`. Change targets,
  capabilities and plist keys there, never in Xcode's editors.
- **One config file:** identifiers are never hard-coded in Swift. Code gets the
  app group from `AppGroup` in HushKit, which reads it from Info.plist.
- **Logic goes in HushKit, with tests.** The app and the extensions stay thin.
  Extensions get very little memory and time, so keep them small.
- **Screen Time types exist only on iOS.** HushKit's logic is written against
  small protocols so `swift test` can run it on the Mac with fakes. The code
  that touches FamilyControls or ManagedSettings sits in
  `Sources/HushKit/ScreenTime/` behind `#if os(iOS)`.
- **Tests use Swift Testing** (`import Testing`, `@Test`, `#expect`), not XCTest.
- **Swift 6 language mode**, SwiftUI, Observation (`@Observable`), async/await.
  **No third-party dependencies** unless asked.
- **Shields:** one named `ManagedSettingsStore` per block group, one
  `DeviceActivityName` per rule. Save to the app group before shielding, so
  what is blocked can always be found and lifted again. iOS shields at most
  50 individually picked apps and 50 categories at once (`ShieldLimit`).
- **Screen Time access:** `AuthorizationCenter.authorizationStatus` reads
  `.notDetermined` at the start of every launch until `requestAuthorization`
  has succeeded in that launch, and it must be read on the main queue.
  `BlockingModel` remembers the approval and confirms it silently at launch.
  Never decide what to show from the raw status alone.
- **Callbacks from Apple's frameworks:** a closure written in main-actor code
  and handed to a framework (a Combine `sink`, a completion handler) must be
  marked `@Sendable`. Otherwise Swift 6 treats it as main-actor code and traps
  when the framework calls it from another thread.
- **Design:** dark first, muted colours, one accent, soft motion. Colours come
  from `Theme` in `HushApp/Design`.
- **Each milestone ends with a commit** and a short checklist in `TESTING.md`
  of what to test by hand on the iPhone. Stop there until it has been tested
  on device.
