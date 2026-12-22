---
name: setup-machine
description: Prepare a developer's Mac for the qa agent - check and install what is missing (Node 22.12+, the agent-device driver, an iOS simulator, an Android emulator, jq, gh), then prove it works with a headless smoke check and print a status table. Assumes Xcode and Android Studio are already installed. Safe to run again; skips what is already there. Use when someone says "prepare my machine", "install the tools", or when the qa agent reports a tool missing.
---

# Set up the machine

Goal: the `qa` agent can boot an iOS simulator and an Android emulator headless, install a build, tap through it and take screenshots. Xcode and Android Studio are already installed; this adds only what the agent needs on top. The person only clicks OS prompts (password, "allow").

## Rules
- **Check first, install only what is missing.** Start and end with `bash ~/.claude/skills/setup-machine/scripts/check.sh`. It only reads.
- **Headless.** Never `open`, never `open -a Simulator`, never an emulator without `-no-window`.
- **Ask once** before the first install: list what will be installed. Then run everything without more questions.
- Commands that need a password (`sudo`, `gh auth login`) are interactive: ask the person to run them in this session with `! <command>`, then continue.
- Do not uninstall, upgrade or reconfigure tools that already work. Do not touch the person's own simulators or AVDs.

## 1. Install what is missing

| Tool | Check | Install |
|---|---|---|
| jq, gh | `jq --version`, `gh --version` | `brew install jq gh` |
| gh login | `gh auth status` | ask the person: `! gh auth login` (GitHub.com, HTTPS, browser) |
| Xcode command line | `xcode-select -p` shows `Xcode.app` | `! sudo xcode-select -s /Applications/Xcode.app`, then `xcodebuild -runFirstLaunch` |
| iOS runtime | `xcrun simctl list runtimes` has an iOS line | `xcodebuild -downloadPlatform iOS` |
| iOS simulator | `xcrun simctl list devices available \| grep iPhone` | `xcrun simctl create qa-iphone "<newest iPhone in simctl list devicetypes>" <runtime id>` |
| Java 17+ | `java -version` (macOS has a stub `java` that only offers to install one: it counts as missing) | use Android Studio's: `export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"` in `~/.zshrc`, or `brew install --cask zulu@17` |
| Android SDK on PATH | `adb version`, `emulator -version` | Android Studio's SDK: `export ANDROID_HOME="$HOME/Library/Android/sdk"` and add `$ANDROID_HOME/platform-tools`, `$ANDROID_HOME/emulator` to `PATH` in `~/.zshrc` |
| Android emulator | `emulator -list-avds` | an AVD made in Android Studio (Device Manager) is enough; otherwise `sdkmanager "system-images;android-36;google_apis;<abi>"` (`arm64-v8a` on Apple silicon) and `avdmanager create avd -n qa-pixel -k "system-images;android-36;google_apis;<abi>" -d pixel_9` |
| Node 22.12+ | `node -v` | `brew install node@22` (or the person's nvm: `nvm install 22`) |
| agent-device (driver) | `agent-device --version` | `npm install -g agent-device` |

## 2. Smoke check
Prove the tools work together. Name everything `cc-qa-smoke`, delete it at the end.

```bash
# iOS
U=$(xcrun simctl create cc-qa-smoke "<iPhone type>" <runtime id>); xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" -b
agent-device open com.apple.Preferences --udid "$U" --session cc-qa-smoke     # prints an accessibility tree with @refs
agent-device press 'text="General"' --settle --session cc-qa-smoke             # tap works
agent-device screenshot "$TMPDIR/cc-qa-smoke-ios.png" --pixel-density 3 --session cc-qa-smoke
agent-device close --session cc-qa-smoke
xcrun simctl shutdown "$U"; xcrun simctl delete "$U"

# Android
emulator -avd <avd> -no-window -no-audio -no-boot-anim -no-snapshot-save -read-only &
adb wait-for-device; until [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ]; do sleep 2; done
agent-device open com.android.settings --serial emulator-5554 --session cc-qa-smoke-a
agent-device screenshot "$TMPDIR/cc-qa-smoke-android.png" --session cc-qa-smoke-a
agent-device close --session cc-qa-smoke-a
adb -s emulator-5554 emu kill
```
The first iOS `open` builds the driver's runner once. Look at both screenshots (downscale first: `sips -Z 1000`). If a step fails, fix the cause and rerun that step; do not report "ready" on a failed smoke check.

## 3. Report
Run `check.sh` again and show a short table:

| Area | Status |
|---|---|
| iOS simulator | ready: qa-iphone (iPhone 17 Pro, iOS 27.0) |
| Android emulator | ready: Pixel_9_API_36 |
| Driver | agent-device 0.22.x, smoke check passed on iOS and Android |
| GitHub | logged in as <login> |
| Not done | <what and why> |

Then one line: "Restart Claude Code if PATH changed, then say 'start <ticket>'."
