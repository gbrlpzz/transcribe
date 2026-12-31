#!/usr/bin/env bash
# Transcribe in one line: the app, the `transcribe` command, and the skill
# that lets Claude and other agents use it.
#
#   curl -fsSL https://raw.githubusercontent.com/gbrlpzz/transcribe/main/install.sh | bash
#
# Command and skill are links into the app, so its updates cover them too.
set -euo pipefail
APP=/Applications/Transcribe.app
SKILL=$APP/Contents/Resources/skill

if [ "$(uname -m)" != arm64 ] || [ "$(sw_vers -productVersion | cut -d. -f1)" -lt 26 ]; then
    echo "Transcribe needs Apple Silicon and macOS 26 or later." >&2
    exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
zip=$(curl -fsSL https://api.github.com/repos/gbrlpzz/transcribe/releases/latest |
    grep -o 'https://[^"]*/Transcribe-[^"]*\.zip')
curl -fsSL "$zip" -o "$tmp/app.zip"
ditto -xk "$tmp/app.zip" "$tmp"
codesign --verify --strict "$tmp/Transcribe.app"
pkill -x Transcribe || true
rm -rf "$APP"
mv "$tmp/Transcribe.app" "$APP"

link() {    # never over a file or folder of yours
    mkdir -p "$(dirname "$2")"
    if [ -e "$2" ] && [ ! -L "$2" ]; then echo "• kept your own $2"; return; fi
    ln -sfn "$1" "$2"
    echo "✓ $2"
}
echo "✓ $APP"
link "$SKILL/transcribe" "$HOME/.local/bin/transcribe"
link "$SKILL" "$HOME/.claude/skills/transcribe"
link "$SKILL" "$HOME/.agents/skills/transcribe"
open "$APP"
echo "Press ^Space to dictate, or ask your agent to transcribe a file."
