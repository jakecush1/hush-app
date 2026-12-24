# Testing Hush on your iPhone

Blocking doesn't work in the simulator, so each milestone ends with checks to
do by hand on a real iPhone (iOS 17 or later). Tick them off in order. If one
fails, stop there and note what you saw.

## One-time setup

1. **Join the Apple Developer Program** (the paid, yearly one) at
   developer.apple.com/programs. A free Apple Account can't sign apps that use
   Family Controls or Sign in with Apple.
2. **Install Xcode** from the Mac App Store. Open it once, accept the licence,
   and let it install the iOS platform when it offers. Then in Terminal:
   ```sh
   sudo xcode-select -s /Applications/Xcode.app
   xcodebuild -version        # prints the Xcode version when this worked
   ```
3. **Sign in to Xcode:** Xcode > Settings > Accounts > + > Apple Account.
4. **Fill in `Config.xcconfig`** (the file at the top of this repo):
   - `HUSH_BUNDLE_ID_PREFIX`: a reverse-domain prefix that is yours, such as
     `com.yourname`.
   - `HUSH_TEAM_ID`: the 10-character Team ID from developer.apple.com >
     Account > Membership details.
   - `HUSH_APP_GROUP`: leave it as it is unless you want a different name.
5. **Generate the project and open it:**
   ```sh
   xcodegen generate
   open Hush.xcodeproj
   ```
6. **Get the iPhone ready:** plug it in and tap Trust. The first time you run
   an app, iOS asks for Developer Mode: Settings > Privacy & Security >
   Developer Mode, turn it on, and let the phone restart.
7. **Check signing:** in Xcode, click the blue Hush project icon at the top of
   the left sidebar. For each of the five targets (HushApp, ActivityMonitor,
   ShieldConfig, ShieldAction, ActivityReport) open Signing & Capabilities.
   Each should show your team and no red errors. If the app group is red,
   click the refresh arrow under App Groups.
8. **Run it:** choose the HushApp scheme and your iPhone in the toolbar, then
   press Run (Cmd-R).

## M0: it builds and installs

- [ ] This command ends with `BUILD SUCCEEDED`:
  ```sh
  xcodebuild -project Hush.xcodeproj -scheme HushApp \
    -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
  ```
- [ ] `cd Packages/HushKit && swift test` passes.
- [ ] Run from Xcode installs Hush on the iPhone. Its icon is a moon on a dark
      background.
- [ ] Hush opens on a dark screen and does **not** say "Hush isn't set up
      yet". That message means the app group isn't signed correctly (step 7).

## M1: block one group

Pick things you can do without for a few minutes. Don't pick Settings.

**Permission**

- [ ] The first launch shows onboarding: "Put your distractions to sleep.",
      three short reasons and one button.
- [ ] Tap **Allow Screen Time access**. iOS shows its own prompt. Tap
      **Don't Allow**. You stay on onboarding and a short note appears.
- [ ] Tap the button again and allow it, confirming with Face ID or your
      passcode. Hush moves to the "Hush is off" screen.

**Choosing**

- [ ] Tap **Choose what to block**. Apple's picker opens.
- [ ] Pick one app, one whole category and, if the picker offers websites, one
      website. Tap Done.
- [ ] The card shows the counts, such as "1 app · 1 category · 1 website", and
      a row of their icons.
- [ ] Swipe Hush away in the app switcher and open it again. It opens
      straight to the same screen with the same counts: no onboarding and no
      permission prompt.

**Blocking**

- [ ] Tap **Block now**. The screen changes to "Hush is on".
- [ ] Open the app you picked. iOS covers it with its block screen.
- [ ] Open an app from the category you picked. It is covered too.
- [ ] Open the website you picked in Safari. It is covered too.
- [ ] Swipe Hush away in the app switcher. The picked app is still blocked.
      Open Hush again: it still says "Hush is on".
- [ ] Tap **Change**, add one more app and tap Done. That app is blocked
      straight away, without tapping anything else.
- [ ] Tap **Unblock**. Everything you picked opens normally again.
- [ ] Tap **Block now**, then **Change**, and untick everything. Hush turns
      itself off.

**Leaving**

- [ ] Block again. Then go to Settings > Screen Time > Apps With Screen Time
      Access (near the bottom of the page; the wording varies a little between
      iOS versions) and turn Hush off. The blocked apps open again.
- [ ] Open Hush. It is back on onboarding and says access is off.

## If something stays blocked

Turn Hush off in Settings > Screen Time > Apps With Screen Time Access, or
delete Hush. Either one removes every block Hush has put up.

## When a check fails

Note which check it was, what you saw instead, and any red error text from
Xcode. For crashes, the lines at the bottom of Xcode's console are the useful
part.
