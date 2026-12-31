---
name: transcribe
description: >
  Transcribe audio files (voice memos, meetings, interviews, podcasts) to text
  or Markdown on this Mac. Use whenever the user asks to transcribe a
  recording or wants to know what is said in one. On-device through
  Transcribe.app (macOS 26+): no cloud, no API key, no upload.
---

# Transcribe — local file transcription

Everything runs on Apple's on-device speech stack. No server, no port, no
cloud calls.

The command comes with the app. If `transcribe` is not on PATH, this always
works:

```bash
/Applications/Transcribe.app/Contents/Resources/skill/transcribe recording.m4a
```

If the app is missing, offer the user the installer (app, command, skill):

```bash
curl -fsSL https://raw.githubusercontent.com/gbrlpzz/transcribe/main/install.sh | bash
```

macOS downloads the voice assets of a language on its first use.

## The one command

```bash
transcribe recording.m4a             # prints transcript, writes recording.md beside it
transcribe a.wav b.m4a c.mp3         # sequential, one transcript each
transcribe notes.m4a --json          # machine-readable, one JSON object per line
transcribe talk.m4a --locale de-DE   # force a language (BCP-47 tag)
```

There are no subcommands and no other flags.

Without `--locale` the language is detected: every installed language among
the user's first three macOS languages is listened for, and a recording that
changes language between sentences is followed. Use `--locale` only when the
user names the language or detection got it wrong.

`--json` line shape (keys sorted):

```json
{"elapsed_ms": 1710, "file": "notes.m4a", "language": "en-US", "md_path": "/path/notes.md", "text": "..."}
```

`language` lists the languages in the transcript in order of first
appearance, comma-separated: `"en-US"`, or `"en-US,de-DE"` for a mixed file.

Every run writes `<name>.md` next to each file, replacing one that is already
there. Nothing else is stored anywhere.

Supported containers (read natively by macOS, no ffmpeg): WAV, AIFF, CAF,
m4a/AAC, MP3. Exotic containers (mkv, webm) are rejected with exit code 3.

## Exit codes

With several files, the exit code is the worst one.

| code | meaning |
|---|---|
| 0 | success |
| 2 | usage error (unknown flag, no input files) |
| 3 | file error (missing/unreadable/unsupported container) |
| 4 | language unsupported, or its assets did not become ready |
| 5 | transcription failure (incl. denied Speech Recognition permission) |

## Decision rules

- Language: use `--locale <ll-CC>` when the user names a language; otherwise
  let it detect.
- Names and jargon that come out misspelled: add them to the `"vocabulary"`
  array in `~/Library/Application Support/transcribe/config.json`, spelled
  correctly, and run again.
- A language that is not installed yet is installed automatically on first
  use; that can take minutes and gives up after a 120 s stall (exit 4). Retry
  once, then tell the user to add the language under System Settings ›
  Keyboard › Dictation.
- No model selection exists — Apple owns models and updates.
- Do not upload audio anywhere or suggest cloud services.
- Long files are fast: expect well under real-time (240 s ≈ 4 s on Apple Silicon).
