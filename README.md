# Transcribe

Dictation for you, transcription for your agents. A menu-bar app for macOS 26
on Apple's on-device speech stack, and a command Claude and other agents can
call. 453,840 bytes. No models, no Python, no ffmpeg, no server, no API key.

    curl -fsSL https://raw.githubusercontent.com/gbrlpzz/transcribe/main/install.sh | bash

Measured on an M4, warm: text is ready about 55 ms after you stop; the paste
follows a fixed 120 ms later, a wait some apps need to accept it. A 4-minute
file transcribes in about 5 s in Auto, 4.3 s with the language pinned.

## Use

- **^Space** (configurable): dictate; the transcript pastes into the focused
  app. The capsule pill rides below the notch — a live waveform while you
  speak, "Transcribing…" while it thinks, a green check when done. Click or
  Esc cancels.
- Right-click a WAV/AIFF/CAF/M4A/MP3 in Finder › Quick Actions › Transcribe
  (`make quick-action-install`), or use the CLI: a `<file>.md` transcript
  appears beside it.
- **Language** menu: Auto, or any language this Mac's speech stack offers.
  Auto listens for your first three macOS languages at once (System
  Settings › General › Language & Region) and writes down whichever is
  spoken — sentence by sentence, so a dictation or recording may change
  language midway. Pin a language to switch that off.
- **Vocabulary**: names and jargon it keeps misspelling go in
  `~/Library/Application Support/transcribe/config.json`, spelled the way
  they should come out: `"vocabulary": ["Gabriele Pizzi", "Kubernetes"]`.
  Near-misses it was unsure of are rewritten; words it heard clearly are
  left alone.
- **Nothing persists.** A dictation lives in your clipboard; a file
  transcript lives in the `.md` beside the audio. The app forgets the rest.

## Install

The line at the top installs three things: the app, the `transcribe` command
in `~/.local/bin`, and the skill for Claude (`~/.claude/skills`) and other
agents (`~/.agents/skills`). Or paste it to your agent and let it do it. The
app updates itself, and the command and skill with it.

By hand: unzip a [release](https://github.com/gbrlpzz/transcribe/releases) and
drag `Transcribe.app` to /Applications. The app is self-signed, so macOS asks
you to allow it once under System Settings › Privacy & Security. Then, for
Claude:

    ln -s /Applications/Transcribe.app/Contents/Resources/skill ~/.claude/skills/transcribe

Apple Silicon, macOS 26+.

## Agents

Ask: *“transcribe interview.m4a and list the decisions.”* The skill tells the
agent how. The audio stays on the Mac; the text goes wherever your agent runs.
Any agent that can run a command can use it without the skill:

    transcribe notes.m4a --json
    # {"file","text","language","elapsed_ms","md_path"}
    transcribe talk.m4a --locale de-DE   # one language only

Without `--locale` it is Auto, as above; `language` then lists what was
spoken, in order: `"en-US,de-DE"`.

Missing language assets install automatically. Exit codes: 0 ok · 2 usage ·
3 unreadable file · 4 language not ready · 5 failed.

## Build

    make app     # app/dist/Transcribe.app
    make dist    # release zip
    make test    # test battery (dictbench latency harness lives beside it)

## Privacy

On-device. No analytics; network only for the update check at launch,
which installs a newer release by itself.
docs/PRIVACY.md · docs/APPLE-SPEECH-API-NOTES.md · docs/TROUBLESHOOTING.md

## License

MIT — see LICENSE. Copyright (c) 2026 Gabriele Pizzi
