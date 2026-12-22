#!/bin/bash
# Prints one line per tool the qa agent needs: name, status (ok / missing / old), detail.
# Read-only: installs nothing, changes nothing. Safe to run any time.
set +e
arch="$(uname -m)"
row() { printf '%-16s %-8s %s\n' "$1" "$2" "$3"; }
have() { command -v "$1" >/dev/null 2>&1; }

echo "platform: $(uname -s) ($arch)"
row TOOL STATUS DETAIL

have jq && row jq ok "$(jq --version)" || row jq missing "required by the kit hooks"
have git && row git ok "$(git --version | awk '{print $3}')" || row git missing ""
if have gh; then
  if gh auth status >/dev/null 2>&1; then row gh ok "logged in as $(gh api user -q .login 2>/dev/null)"; else row gh not-auth "run: gh auth login"; fi
else row gh missing ""; fi

if have node; then
  v="$(node -v | tr -d v)"; maj="${v%%.*}"; min="$(echo "$v" | cut -d. -f2)"
  if [ "$maj" -gt 22 ] || { [ "$maj" -eq 22 ] && [ "$min" -ge 12 ]; }; then row node ok "$v"; else row node old "$v (agent-device needs >= 22.12)"; fi
else row node missing "agent-device needs >= 22.12"; fi
if have agent-device; then row agent-device ok "$(agent-device --version 2>/dev/null)"; else row agent-device missing "npm install -g agent-device"; fi

if have java && java -version >/dev/null 2>&1; then
  jv="$(java -version 2>&1 | head -1 | sed -E 's/.*version "([0-9]+).*/\1/')"
  [ "${jv:-0}" -ge 17 ] 2>/dev/null && row java ok "$jv" || row java old "${jv:-unknown} (need 17+)"
else row java missing "need 17+ (macOS ships a java stub that only prompts to install one)"; fi

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
[ -z "$sdk" ] && [ -d "$HOME/Library/Android/sdk" ] && sdk="$HOME/Library/Android/sdk"
if [ -n "$sdk" ] && [ -d "$sdk" ]; then
  row android-sdk ok "$sdk"
  [ -x "$sdk/platform-tools/adb" ] && row adb ok "$("$sdk/platform-tools/adb" version | head -1 | awk '{print $NF}')" || row adb missing "sdkmanager platform-tools"
  if [ -x "$sdk/emulator/emulator" ]; then
    row emulator ok ""
    avds="$("$sdk/emulator/emulator" -list-avds 2>/dev/null | grep -v '^INFO' | tr '\n' ' ')"
    [ -n "$avds" ] && row avd ok "$avds" || row avd missing "create one in Android Studio (Device Manager)"
  else row emulator missing "sdkmanager emulator"; fi
else row android-sdk missing "install Android Studio, or set ANDROID_HOME"; fi

if xcode-select -p 2>/dev/null | grep -q Xcode.app; then row xcode ok "$(xcodebuild -version 2>/dev/null | head -1)"; else row xcode missing "install Xcode, then sudo xcode-select -s /Applications/Xcode.app"; fi
rt="$(xcrun simctl list runtimes 2>/dev/null | grep -E '^iOS' | tail -1)"
[ -n "$rt" ] && row ios-runtime ok "$rt" || row ios-runtime missing "xcodebuild -downloadPlatform iOS"
sims="$(xcrun simctl list devices available 2>/dev/null | grep -E '^\s+iPhone' | sed -E 's/^ +//; s/ \(.*//' | head -3 | tr '\n' ',')"
[ -n "$sims" ] && row ios-simulator ok "$sims" || row ios-simulator missing ""
have brew && row brew ok "" || row brew missing "needed to install the rest"
row disk-free info "$(df -h "$HOME" | tail -1 | awk '{print $4}')"
