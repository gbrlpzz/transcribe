# Changelog

## 1.5.1 — The missing language

- Fixed: after an upgrade from an early version, a language could stay
  missing for good, and its speech came out as nonsense in another one. macOS
  lets an app reserve five languages and keeps them; older versions had filled
  the five. The app now gives back those it no longer uses, and logs a
  language that fails to install.
- Fixed: the hidden pills told each other to hide 65,000 times at launch, a
  second of wasted CPU, and could do it again after a dictation.

## 1.5.0 — For you and your agents

- Agents: the app carries its own skill and `transcribe` command. One line
  installs app, command and skill for Claude and other agents, and app
  updates keep all three current (`install.sh`).
- Fixed: launched by an agent or a terminal that declares no use of speech,
  the CLI was killed by macOS without a word. It no longer asks for a
  permission that files do not need (checked on macOS 26.7.3).
- Fixed: Esc and an immediate restart let the cancelled dictation tear down
  the new one, or hang it.
- Fixed: a microphone change mid-dictation (AirPods connect) lost the rest.
  Dictation carries on with the new one; with none left, it pastes what it
  heard.
- Fixed: custom hotkeys. 34 of 36 letters and digits registered another key.
  If you had settled on one that worked by accident, check it.
- Fixed: picking a language erased vocabulary added since launch. A
  config.json with a mistake in it is now left alone.
- Fixed: after a microphone failed to start, the next dictation recorded
  nothing. A denied microphone now asks for the microphone.
- Updater: installs only a bundle signed like the running app, and waits for
  a running dictation or file.
- README: no more claim that files can be dropped on the menu-bar icon.
- Stress: 120 rapid start/stop/cancel cycles, a 30-minute mixed-language
  recording complete to the sentence, memory flat at about 30 MB.
- Debloat: app code 2,822 → 2,309 lines, binary 529,840 → 453,840 bytes.
  Still nothing but Apple's frameworks.

## 1.4.0 — Polyglot

- Auto now listens for your first three macOS languages at once instead of
  the system language alone, and writes down whichever is spoken. It
  follows a change of language between sentences, in dictation and in
  files. One transcriber per language hears the same audio; each word comes
  back with a confidence, and the transcript is the best path through
  them, cut at sentence ends. Pinning a language is the old single path,
  unchanged.
- Vocabulary: `"vocabulary": ["Gabriele Pizzi", "Kubernetes"]` in
  config.json. Apple's transcriber ignores vocabulary hints (measured), so
  near-miss spellings are corrected afterwards — only where the recognizer
  itself was unsure, so "window" never becomes "Winnow".
- Missing assets for the Auto languages are requested from macOS at launch,
  in the background.
- `--json`: `language` lists the languages in the transcript, in order
  ("en-US,de-DE").
- Fixed: an audio file with no audio in it hung the job forever. It is now
  a file error (exit 3).
- Measured, three languages against one: stop-to-text 79 → 89 ms (p50); a
  4-minute recording 4.0 → 5.6 s. On two 4-minute English recordings Auto
  never left English. Mixed-language checks so far are synthesized voices.
- The Language menu names what Auto listens for.
- Binary: 464,768 → 529,840 bytes.

## 1.3.2 — Loose ends

- Fixed: dictation pasted two spaces between sentences. Finals carry their
  own leading space; they are now concatenated as-is, like the file lane.
- Fixed: Auto picked the first variant the speech stack lists when the
  system region has none (en-CH dictated in en-CA) while files fell back to
  en-US. Both now resolve the same way: exact variant, else the language's
  default region (en-US, it-IT), else any variant.
- Fixed: the 3 s drain timeout after finalize could not fire — it waited
  for the very task it was timing out. A stuck result stream is now
  cancelled at the deadline.
- Fixed: a session that failed while stopping raised two alerts.
- Fixed: alerts opened behind the frontmost app.
- The hotkey-conflict alert pointed at a `transcribe config set` command
  that no longer exists; it now reveals config.json.
- Updater: replaces the bundle it is running from (not a fixed
  /Applications path), and stages the new copy beside it before anything
  is removed — a failed copy leaves the installed app untouched.
- Language menu sorted by name, built once instead of on every open.
- Quick Action: the Python-era fallback script is gone; it only hands
  files to the app.
- Docs and the agent skill describe the app as it is (no sessions, no
  `doctor` / `languages` / `file` subcommands; the update check is
  automatic).
- `make dist` refuses to zip an ad-hoc signed bundle: installed copies
  auto-update to that zip, and an ad-hoc signature would revoke their
  Microphone, Speech and Accessibility grants.
- Signing: the Apple Development certificate behind earlier releases
  expired, so releases are now signed with the self-signed "Transcribe Code
  Signing" certificate (valid to 2046). macOS ties permissions to the
  signature: after this update it asks once more for Microphone, Speech
  Recognition and Accessibility. If pasting stays off, remove Transcribe
  from the Accessibility list and add it again.
- Binary: 448,464 → 464,768 bytes. 572 bytes of code crossed a
  16,384-byte page boundary in __TEXT.

## 1.3.1 — One capsule width

- Recording, transcribing, and the success flash now share one exact
  capsule width (the recording pill's), so state changes morph content
  without resizing the frame. File jobs keep content-fitting for long
  names.

## 1.3.0 — Back to the pill

- The tetrahedron experiment ends: the HUD is the 1.0.0 capsule again —
  translucent pill below the notch, live waveform riding your voice, the
  medium-pill + circle cluster for concurrent file jobs. Sounds were never
  changed (Pop / Tink / Blow).
- The engine regained its 20-line RMS level tap to feed the waveform;
  nothing else moved.
- Kept every minimization: trimmed menu, one-command CLI, no sessions or
  archives, silent empty/failure handling, full-auto updater, launch at
  login.

## 1.2.7 — Glass, and a cast that finally renders

- The cast shadow is drawn literally now: a convex-hull silhouette layer
  whose own shadow does the casting — soft and diffuse per Apple's shadow
  language (radius 9, 32 %, zero offset: light straight through the
  screen). The previous root-layer shadow never rendered for sublayer-only
  content — measured zero pixels in a layer-tree probe.
- Glassier body: faces are translucent white (58 %) with a specular bevel
  stroke nudged toward the key light; the icon's gray edge recipe stays.

## 1.2.6 — The shadow actually ships

- Fixed: AppKit's default bounds clipping amputated the projection shadow
  before it reached the screen — you were never seeing it. Layer-backed
  views now opt out of default clipping and the silhouette halo renders.
- Shadow strengthened (45 % opacity, radius 10) and the body made
  near-opaque (96 %) so dense textured backgrounds can't eat the form.

## 1.2.5 — Projection shadow

- The solid now casts a soft silhouette shadow straight onto what's behind
  it (orthogonal light, zero offset): form reads against any window in any
  appearance. Five lines on the root layer — no new layers, no assets.

## 1.2.4 — Unfreeze + softer edge

- Fixed: after one finished dictation the solid froze at the done pose and
  never spun again — the settled flag wasn't cleared when a new run started.
- The edge hairline now uses the app icon's own stroke recipe (soft gray,
  hairline width) instead of a heavy near-black outline: still legible on
  light backgrounds without reading as drawn-on.

## 1.2.3 — Done lands as the icon

- The settle no longer stops at an arbitrary angle: the solid now arcs to
  the app-icon pose — vertex pointing at you inside an upright triangle —
  so completion is unmistakable from any spin state.
- Light-mode contrast: edge hairline darkened and doubled in weight
  (0.4 pt → 0.8 pt), contact shadow deepened. Same geometry, same motion,
  same line count.

## 1.2.2 — Launch at login

- Transcribe now starts on every login. The first launch registers it via
  SMAppService (macOS asks once under Login Items); later launches are
  silent no-ops, and opting out in Settings stays respected.

## 1.2.1 — Settle fix

- The done-pose settle is a fixed 0.8 s easeOutCubic that always completes
  (the 1.2.0 exponential decay crawled and read as never settling).
- The success flash holds 2.6 s — full settle plus a still moment, instead
  of dismissing the solid mid-settle at 1.6 s.

## 1.2.0 — One solid, nothing extra

- One tetrahedron, three behaviors: recording spins gently about one axis,
  transcribing tumbles reversed and faster about another, done eases into the
  canonical diamond rest pose and is still.
- HUD doubled in size; multiple HUDs distribute symmetrically around the
  notch center.
- Menu trimmed to Language / About / Quit: the hotkey is the dictate path,
  the Finder Quick Action is the file path, updates are automatic.
- **Sessions removed.** A dictation lives in the clipboard; a file transcript
  lives in the `.md` beside the audio. No WAV archive, no metadata, no TTL
  sweeper — the app forgets everything else.
- **CLI reduced to one command**: `transcribe <audio> [--json] [--locale ll-CC]`
  (`doctor` and `languages` verbs removed — the Language menu handles
  languages).
- **Lean full-auto updater**: checks GitHub at launch, downloads and swaps
  silently.
- App icon: corner-on tetrahedron, white on white, dead center.
- Install-event machinery, lane-id tracking, and retention config deleted.
- Battery: 32 cases + live smoke.

## 1.1.0 — Solid HUD

- The capsule pill is gone. The HUD is now a white translucent solid floating
  below the notch. Hairline edges, faint bloom, diffused contact shadow.
  Click still cancels, Esc still works, all flash timings unchanged.
- Empty/failure flashes removed: the HUD stands down silently and the existing
  alert path carries failure news. Success is the only flash.
- Language menu lists every locale macOS's speech stack offers (nothing
  hard-coded); startup warms only the system language.
- HUD + solid code: 810 → 418 lines; engine input-meter plumbing deleted;
  vector-only rendering — no assets, no new frameworks.
- Dead LocaleManager surface removed (`markActive`/`markInactive`,
  `releaseReservation`, `cancelInstall`, `readyLocales`, `currentReservations`)
  — zero production callers.
- Repo: legacy Python build/test artifacts and three unreferenced root icons
  removed; `.gitignore` reduced to native-only rules; release zip now zlib
  level 9.
- Battery: 47 cases + live smoke (was 50); `make test` added.

## 1.0.0 — Leggerissimo

Native rebuild on Apple's on-device speech stack (macOS 26 `SpeechAnalyzer`). The Python
engine, HTTP server, uv toolchain, model downloads, and ffmpeg dependency are gone.

Measured on the reference M4 (warm, p50 unless noted):

- dictation stop→paste-ready 58 ms (en), 42 ms (de); auto dual-language 68 ms; p95 122 ms
- file RTF 0.0175x cold / 0.0168x warm on a 240,000 ms recording; AAC identical within noise
- app bundle 621,567 B (binary 601,904 B signed, icon 15,613 B); release zip 256,394 B
- installed footprint: from ~1.5 GB (Python toolchain + models) to 621,567 B
- 50-case test battery green; live dual-lane, cancel-storm ×20, double-tap regression verified

Added:
- streaming recognition during speech (internal; paste latency is the visible effect)
- auto language mode: two recognizers on one stream, best committed lane wins (+4 ms)
- Language submenu (Auto/en/it/de/es variants) persisting to config.json
- universal `transcribe` CLI inside the app binary (file · doctor · languages), single-binary
  dispatch via argv[0]; agent-agnostic SKILL.md
- docs/APPLE-SPEECH-API-NOTES.md: verified field notes on the new Apple speech API

Changed:
- sessions and `<file>.md` outputs are byte-identical to 0.6.0 (sha256-verified)
- config.json gains `locale`; obsolete keys are ignored and no longer written
- minimum macOS is now 26

Removed:
- Python package, pytest suite, pyproject/uv packaging, engine server, port key
- model downloads and HF cache (~538,968,064 B), ffmpeg requirement, engine skill plumbing

## 0.6.0 — diet engine + honesty pass (unreleased)

Measured vs 0.5.0 on Apple M4, macOS 26.2 (August 2026). Every number below
is from an actual run. Dictation E2E was re-measured on the merged engine
under ~2x background system load: treat those rows as "unchanged within
noise" rather than regressions — the wins that are robust to load are listed
with their own isolated measurements.

| Area | 0.5.0 | 0.6.0 | Delta |
|---|---|---|---|
| Tool install size | 1,095,191,040 B | ~260,046,848 B fresh venv (`du -sk`) | −76% |
| Engine cold import (`import mlx_whisper`) | ~620–730 ms | ~122–142 ms steady | −~500 ms |
| Dictation fixed paste delay | +120 ms every utterance | kept after live testing showed synthetic Cmd+V races some apps' input handling | reliability first |
| ffmpeg decodes per dictation utterance | 2 (~31 ms each) | 0 (PCM read in-process) | −~31–62 ms per utterance |
| Short-utterance E2E (HTTP) | 1,020 ms median | 1,070 ms under 2x higher background load; unchanged within noise, minus the deleted paste delay and ffmpeg decodes | engine-side flat, app-side faster |
| Language detection cost | ~59–61 ms (ffmpeg spawn + decode) | **19–22 ms** (in-process PCM) | ~3x |
| Cold start to ready | 740 ms | **430 ms** | −42% |
| Stop → warm restart | 410 ms | **320 ms** | −22% |
| Engine idle memory | 1.0 GB footprint (vmmap) | **0.91 GB** footprint / 87 MB RSS | better |
| Dictate during file jobs | blocked (`engine busy` until the job ends) | utterance served from a temporary second model lane; lane auto-evicts when idle | parallel again |
| Long-session stability | quality can drift after dozens of jobs in one process | engine quietly rebuilds its warm model every 40 transcriptions (~0.5 s, invisible) | bounded |
| Engine memory idle-warm | ~1.0 GB physical footprint | ~1.0 GB (unchanged; weights dominate) | honest wording replaces "<0.9 GB" claim |
| Language detection honesty | claimed ~25 ms | measured 58.8–61.1 ms, docs corrected | truth |
| Release zip junk | 14 `__MACOSX/` entries | 0 entries (23 → 9 zip entries) | clean |
| Repo weight | +208 KB committed icon artifacts | deleted (regenerable via one script) | hygiene |
| App code | DictationPill 875 → 797 LOC (state table); 358 Swift lines deleted / 276 added app-wide (measured vs 0.5.0) | simpler |

- **Diet engine**: the runtime now uses
  [mlx-whisper-diet](https://github.com/gbrlpzz/mlx-whisper-diet), our public
  slim drop-in fork of mlx-whisper 0.4.3 (same `mlx_whisper` module). It drops
  torch (dead code upstream: nothing imported it) and makes numba/scipy
  optional extras only needed for word timestamps. Same transcripts on the
  default path — verified token-identical output against stock 0.4.3.
- **Dictation path**: the app no longer sleeps 120 ms before pasting, and the
  engine hands decoded PCM to mlx-whisper directly instead of shelling out to
  ffmpeg twice per utterance. ffmpeg is no longer required for dictation or
  WAV file jobs; it stays optional for other media containers.
- **Docs honesty**: language detection documented at its measured ~60 ms (was
  claimed ~25 ms); memory documented as ~1.0 GB physical footprint idle,
  ~1.7 GB peak (the old "<0.9 GB" held only for process RSS); model download
  total stated precisely (~520 MB).
- **Hygiene**: release zips are built without Finder `__MACOSX/` metadata;
  regenerable icon artifacts (208 KB) removed from the repo.

## 0.5.0 — lean pass

One model, one backend, automatic language: everything else deleted.

- Removed the faster-whisper fallback and Intel support; MLX on Apple Silicon is the only path.
- Removed model selection (`turbo`, `turbo-q8` profiles and the `models` command); the release ships only 4-bit whisper-turbo.
- Removed language controls everywhere; language is detected automatically per utterance with whisper-tiny.
- `config.json` shrunk to hotkey, port, and retention settings; unknown legacy keys are ignored.
- New CLI engine controls: `transcribe start`, `stop`, `restart`.
- Menu-bar menu trimmed to Dictate, Transcribe File…, engine status/start-restart, Sessions Folder, About, Quit.
- Engine-ready polling four times faster (0.25 s) so cold starts feel instant.
- New menu-bar controls: engine status row (click to start/restart) and
  `Check for Updates…`, which installs a published release zip and refreshes
  the engine automatically.
- About shows the release version.
- Menu items no longer advertise keyboard chords; the global hotkey stays the
  single way to dictate.
- Engine restarts are faster: model snapshots resolve from the local cache
  without a network round-trip (stop->warm measured 1.7 s -> 0.8 s).
- Removed dead surfaces: unused URL scheme, `listen` alias, legacy storage
  compatibility, empty bench directory.
- Fixed stale app bundle version string.
- File-job `.md` transcripts are written by the engine itself, so a finished job always produces its file even if the requesting app restarted or timed out.
- The engine answers `503 engine busy` immediately instead of silently queueing; dictation requests time out after 90 s, file jobs after 30 min.
