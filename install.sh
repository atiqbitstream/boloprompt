#!/bin/bash
# BoloPrompt one-command installer.
#   ./install.sh              build + bundle BoloPrompt.app
#   ./install.sh --autostart  also launch BoloPrompt at login
#
# Safe to re-run. Builds from source on your Mac — nothing is downloaded except
# the Whisper model (on first dictation) and Swift package dependencies.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
BUNDLE_ID="com.cnitsolution.bolo"
APP="$ROOT/BoloPrompt.app"
SIGN_ID="Bolo Code Signing"
AUTOSTART="${1:-}"

say() { printf "\033[1;36m▶ %s\033[0m\n" "$1"; }
ok()  { printf "\033[1;32m✓ %s\033[0m\n" "$1"; }
err() { printf "\033[1;31m✗ %s\033[0m\n" "$1" >&2; }

# 1. Platform checks ----------------------------------------------------------
say "Checking your Mac…"
if [ "$(uname -s)" != "Darwin" ]; then err "BoloPrompt is macOS-only."; exit 1; fi
if [ "$(uname -m)" != "arm64" ]; then
  err "Apple Silicon (M1–M4) required for on-device Whisper. Intel isn't supported."
  exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
  err "Xcode Command Line Tools missing. Run:  xcode-select --install   then re-run ./install.sh"
  exit 1
fi
if ! command -v swift >/dev/null 2>&1; then err "Swift not found (install Xcode CLT)."; exit 1; fi
ok "macOS + Apple Silicon + Swift ready"

# 2. Optional: Claude Code (only needed for the speech→English-prompt step) ----
if command -v claude >/dev/null 2>&1; then
  ok "Claude Code CLI found ($(command -v claude))"
else
  echo "  Note: 'claude' CLI not found. Raw dictation still works; install Claude Code"
  echo "        (https://docs.claude.com/en/docs/claude-code) to enable English-prompt generation."
fi

# 3. Signing identity ---------------------------------------------------------
if security find-identity -v -p codesigning 2>/dev/null | grep -q "$SIGN_ID"; then
  ok "Signing identity '$SIGN_ID' present"
else
  say "Creating a local code-signing identity (one time)…"
  ./create-signing-cert.sh
fi

# 4. Build --------------------------------------------------------------------
say "Building BoloPrompt…"
./build.sh
ok "Built $APP"

# 5. Optional autostart -------------------------------------------------------
if [ "$AUTOSTART" = "--autostart" ]; then
  PLIST="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"
  say "Installing launch-at-login agent…"
  mkdir -p "$HOME/Library/LaunchAgents"
  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$BUNDLE_ID</string>
    <key>ProgramArguments</key>
    <array><string>/usr/bin/open</string><string>$APP</string></array>
    <key>RunAtLoad</key><true/>
    <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
EOF
  launchctl unload "$PLIST" 2>/dev/null || true
  launchctl load -w "$PLIST"
  ok "BoloPrompt will start at login"
fi

# 6. Done ---------------------------------------------------------------------
cat <<EOF

$(ok "Installation complete!")

Next steps:
  1. open "$APP"
  2. Grant Microphone + Accessibility when asked
     (System Settings → Privacy & Security → Accessibility → enable BoloPrompt),
     then quit and relaunch BoloPrompt once.
  3. Press ⌥Space, speak, press ⌥Space again. First run downloads the Whisper
     model (~1.5–3 GB) one time, then it's instant.

Enjoy talking instead of typing. ⭐ a star helps others find BoloPrompt!
EOF
