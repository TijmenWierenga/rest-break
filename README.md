# RestBreak

Native macOS menu-bar app that reminds you to take short movement breaks to counter prolonged sitting. Tracks active work time, shows guided micro-exercises in a soft full-screen break, and keeps a local daily streak — and never interrupts you while your mic or camera is in use.

## Features

- **Movement breaks on a healthy cadence** — a brief heads-up, then a soft full-screen break (escapable, no special permissions) across all your displays.
- **Guided micro-exercises** — a rotating catalog of movements, each with a one-line cue and step-by-step instructions, plus a timed countdown.
- **Active-time aware** — counts real working time, not wall-clock. Step away and the timer pauses; a long absence already counts as a break.
- **Never interrupts a call** — while your microphone or camera is in use, breaks are held and resume automatically afterward. Works whether you're muted or not.
- **Snooze, with limits** — postpone a break a couple of times, then it's gently enforced.
- **Streaks & history** — see today's count and your daily streak, stored locally.
- **Lives in the menu bar** — no Dock icon, no windows in your way. Optional launch at login.

## Privacy

RestBreak runs entirely on your Mac. There is **no network access, no account, and no telemetry** — settings and history are stored as local JSON in `~/Library/Application Support/RestBreak/`.

Detecting whether the mic/camera is in use reads only the system's *device-in-use* state; it never opens a capture stream, so **no microphone or camera permission is requested** and no permission prompt appears.

## Requirements

- **macOS 14 (Sonoma) or later** — to build and to run.
- **Xcode** with a Swift 6.1+ toolchain, and the Command Line Tools installed.
- **[XcodeGen](https://github.com/yonaskolb/XcodeGen)** — the Xcode project is generated from `project.yml`:
  ```sh
  brew install xcodegen
  ```

## Install (build from source)

There is no signed/notarized release — you build it yourself. It's quick:

```sh
# 1. Clone
git clone <your-repo-url> rest-app
cd rest-app

# 2. Generate the Xcode project from project.yml (it is not checked in)
xcodegen generate

# 3. Build a Release version of the app
xcodebuild -project RestBreak.xcodeproj -scheme RestBreak \
  -configuration Release -derivedDataPath build build

# 4. Install it into /Applications and launch
cp -R build/Build/Products/Release/RestBreak.app /Applications/RestBreak.app
open /Applications/RestBreak.app
```

The app is **ad-hoc signed** (no Apple Developer account needed). Because it isn't notarized, the first time you open it Gatekeeper may say it "cannot be checked for malicious software." If so, right-click `RestBreak.app` in Finder → **Open** → **Open** once to approve it.

RestBreak is a menu-bar app, so look for the **heart icon (♥) in the menu bar** at the top of your screen — there is no Dock icon or window.

### Updating

Re-run steps 2–4 after pulling changes. Quit the running copy first (click the menu-bar icon → **Quit RestBreak**, or `pkill -f /Applications/RestBreak.app`) so the new build takes over.

## Usage

Click the menu-bar icon for the current status, today's count and streak, **Take a break now**, **Pause for today**, and **Settings…**. In **Settings** you can adjust the work interval and break length, choose which exercises are in rotation, toggle sounds and launch-at-login, and turn **Don't interrupt during calls** on or off (on by default).

Defaults: 30-minute work interval, 3-minute break, 5-minute away threshold, snooze +5 min (up to 2×).

## Development

The code follows a **functional core / imperative shell** split:

- **`RestCore/`** — a pure, dependency-free Swift package holding all the logic (the break state machine, work timer, exercise rotation, settings, history). It's time-injected and deterministic, so it's tested without clocks or UI.
- **`RestBreak/`** — the thin AppKit/SwiftUI shell: the menu bar, overlay windows, system reads (idle time, mic/camera state), sounds, and persistence.
- **`Support/Info.plist`**, **`project.yml`** — app metadata and the XcodeGen project definition.

Run the test suite:

```sh
cd RestCore
swift test
```

> **Note:** `RestBreak.xcodeproj` and `build/` are generated and git-ignored. Always run `xcodegen generate` after cloning or after editing `project.yml`.

## License

This project does not yet include a license. Add one (for example, [MIT](https://choosealicense.com/licenses/mit/)) if you intend others to use or contribute to it.
