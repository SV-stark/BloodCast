# Changelog

All notable changes to **BloodCast** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.4.0] - 2026-12-30

### Added
- **Blood `0.0.28` Modular Rewrite**: Split the 2,981-line `main.blood` monolith into focused modules under `bloodcast_ui/` (`model.blood`, `seed.blood`, `feeds.blood`, `storage.blood`, `state.blood`, `theme.blood`, `views.blood`, `main.blood`, `bloodcast_tests.blood`).
- **Full `pkg/kv` State Persistence**: Added `@derive(std.Json)` persistence (`app_state_v1`) saving and restoring queue order, current episode, playback positions, played/favorite/inbox/downloaded flags, speed, volume/mute, skip intervals, auto-advance, remove-finished, auto-delete-downloads, skip silence, sort order, and theme mode.
- **Real Offline Downloads & Delete**: Wired `Msg.ToggleDownload` to `net_worker` for real background audio downloads (`ep_<id>.<ext>`), live `"Saving..."` status, actual disk MB reporting, local file deletion, and optional auto-delete after playing.
- **Volume Slider, Mute, Play Next & Unsubscribe**: Added `bc_mf_set_volume` in `mf_audio.c`, volume/mute controls in both the Player Bar and Now Playing screen, `Play Next` (push to front of queue), and `Unsubscribe` in Subscriptions.
- **Rich RSS Show Notes & Clickable Timestamps**: Parsed `<description>`/`<content:encoded>`/`<summary>` (tag-stripped + HTML-decoded), `<pubDate>`, `<itunes:duration>`, and enclosure `length`, plus clickable `MM:SS`/`HH:MM:SS` jump chips in the Inspector and Now Playing screen.
- **Error/Retry Banner, Sorting, Bulk Actions & Theme Toggle**: Added dismissible Error/Retry banner, episode sorting (`Newest`, `Oldest`, `Duration`, `Unplayed First`), `Archive All`, `Mark All Played`, queue `Top`, compact responsive widths, and `Dark`/`Light`/`System` theme switching (`ui.tokens`).
- **Blood `0.0.28` Package Integrations**:
  - `tls.awslc` for `http.Client.Host` HTTPS.
  - Typed `std.json` decoding for iTunes Search API responses.
  - `schedule` exponential backoff with Full jitter and retries on downloads.
  - `ratelimit` (`AtomicLimiter`) and `pool` (`KeyedPool` with linear `KeyedTicket`) in `net_worker`.
  - `std.url.encode_component` query encoding and `std.mime` detection.
  - `log.File` structured logging (`bloodcast.log`, rotating at 1 MiB).
  - TTL-backed `cache.Cache` wired into artwork uploads and feed deduplication.
  - `std.compress.gzip` transparent RSS decompression and `flac` header detection.
  - `verify` property-based tests (25/25 tests passing).

### Changed
- Upgraded Blood toolchain, `package.lock` (29 verified deps), README, and CI workflow to **0.0.28**.
- Removed deprecated `ui.inbox` dependency and obsolete `integrations.blood`.
- Kept `comdlg32` OPML pickers in `mf_audio.c` (upstream `ui.desktop` `win/desktop_win.c` still fails MSVC x86 linking in Blood `0.0.28` due to `__asm__`).

## [0.3.0] - 2026-12-27

### Added
- **Pure Blood `image` Artwork Decoder**: Replaced Windows-only WIC `bc_decode_image_rgba` in `mf_audio.c` with pure Blood `pkg/image` decoding and square resizing (`decode_image_pure_blood`).
- **Fuzzy Episode Search (`pkg/fuzzy`)**: Live scored fuzzy filtering inside the **Episodes** tab (`ep_q`).
- **Embedded LSM Key-Value Storage (`pkg/kv`)**: Replaced `subscriptions.txt` with linear, compile-time-closed `kv.KvDb` storage (`bloodcast_db/`).
- **Bounded Artwork LRU Cache (`pkg/cache`)**: Added `cache.Cache` (`max_entries: 64`, LRU policy) helper.
- **HTML Entity Decoding (`pkg/html`) & Timezone Helper (`pkg/time`)**: Replaced manual `.replace("&amp;", "&")` with `html.decode_entities` across RSS/OPML parsing and added `format_utc_pubdate`.
- **OPML Import & Export (Settings)**: AntennaPod-compatible `.opml` parser/exporter (`pkg/xml`) using native Win32 file open/save dialogs (`comdlg32` `GetOpenFileNameA` / `GetSaveFileNameA`).
- **`ui.inbox` Layer**: Wired `ui.inbox.Inbox.Memory` into `main()`.
- **Native Blood `0.0.25` Windows PE Icon & Metadata**: Added `windows: Windows { icon: "bloodcast.ico", product: "BloodCast", ... }` to `package.blood` to embed the icon and `VERSIONINFO` directly into `bloodcast_ui.exe`.
- **GitHub Pages Site (`docs/index.html`)**: Landing page inspired by `blood-lang.org` with interactive UI preview, code showcase, package table, and release links.

### Fixed
- Swapped `ui.desktop` file dialogs to Win32 `comdlg32` after upstream Blood `0.0.25` `ui.desktop/win/desktop_win.c` failed MSVC x86 linking (`__asm__`).
- Resolved all `blood lint` warnings across `integrations.blood` and `main.blood` (**0 lint findings**, **10/10 tests passing**).

## [0.2.2] - 2026-12-27

### Added
- **AntennaPod-Style Discover Tab**: Live search via the free iTunes Search API, quick topic chips, direct RSS URL subscription, and curated starter picks.
- **Real Remote JPEG/PNG Artwork**: Native Windows WIC (`windowscodecs.lib`) decoder (`bc_decode_image_rgba`) + `ui.app.Runner` / `ui.Window.upload_image` rendering real cover art via `ui.View.image_styled` across Subscriptions, Episodes, Inspector, Discover, Player Bar, and the sidebar brand icon.
- **Auto-Refresh & Persistent Subscriptions**: Immediately parses and loads real episodes after subscribing, refreshes all subscribed feeds on startup, persists user subscriptions to `subscriptions.txt`, and adds a manual **Refresh All** button in Settings and Subscriptions.

### Changed
- Upgraded Blood toolchain to **0.0.25** (CI and Release workflows updated accordingly).

## [0.2.1] - 2026-12-27

### Removed
- Removed the Flutter Windows edition (`lib/`, `test/`, `windows/`, `pubspec.*`, and related config) so the repository contains only the pure **Blood UI** implementation.

### Changed
- Updated `README.md` and `.gitignore` for the Blood-only repository structure.

## [0.2.0] - 2026-12-27

### Added
- **Blood UI Edition (`bloodcast_ui/`)**: Native GPU-rendered Windows podcast player written in **Blood** (`ui`, `ui.app`, `ui.kit`, `xml`, `audio`, `http`).
- **Real-time HTTPS Podcast Streaming**: Lightweight Windows Media Foundation (`IMFMediaEngine`) shim (`mf_audio.c`) with WinHTTP redirect resolution for multi-hop CDN podcast links (`pscrb.fm`, `podtrac`, etc.).
- **Seekable Progress Bar**: Interactive `ui.kit.slider` scrubbing wired directly to `MfAudio.seek(...)` and `Msg.SeekTo`.
- **Skip Silence Toggle**: Added **Skip Silence** button to the bottom player bar and Settings with live session time-saved counter.
- **RSS Feed Episode Expansion**: Automatic `pkg/xml` parsing of up to 20 real episodes per cached `feed_*.xml` on startup, plus an expanded 18-episode starter catalog across 5 podcasts (*Darknet Diaries*, *99% Invisible*, *The Changelog*, *Radiolab*, *Hardcore History*).
- **Custom BloodCast Icon**: Supersampled crimson **`B`** icon with lower-counter play triangle, pearl-silver gradient, top glass sheen, and radiating broadcast arcs (`bloodcast_icon.png` and multi-size `bloodcast.ico`).
- **Window & App Icon Hookup**: Wired `bloodcast.ico` into both `bloodcast_ui` (`bc_apply_window_icon` via `WM_SETICON`) and the Flutter Windows runner (`windows/runner/resources/app_icon.ico`).
- **Project Tooling**: Added MIT `LICENSE`, `CHANGELOG.md`, `README.md`, and `.gitignore`.

### Fixed
- Resolved working-directory lookup failures when launching `bloodcast_ui.exe` from outside its directory via `bc_init_cwd()` (`GetModuleFileNameA` + `SetCurrentDirectoryA`).
- Fixed `MFSTARTUP_NOSOCKET` preventing Media Foundation network streaming (switched to `MFSTARTUP_FULL`).
- Fixed relative local MP3 paths failing in `IMFMediaEngine::SetSource` via `GetFullPathNameA`.
- Fixed XML `&amp;` entity unescaping in RSS `<enclosure url="...">` attributes.
- Enabled `SetAutoPlay(TRUE)` on `IMFMediaEngine` for immediate stream startup.

### Changed
- Upgraded Blood toolchain to **0.0.24**.

## [0.1.0] - 2026-12-27

### Added
- **Flutter Windows Edition (`lib/`, `windows/`)**: Native compiled Windows desktop podcast app inspired by AntennaPod with:
  - Inbox, drag-and-drop Queue, Subscriptions grid & detail view, filterable Episodes, Downloads, History, Discover (live iTunes Search API), and Settings.
  - Real RSS 2.0 & Atom parser, OPML import/export (AntennaPod-compatible), offline audio downloader, clickable show-note timestamps, and Podlove chapters.
  - Variable playback speed (`0.5x`–`3.0x`), sleep timer, volume/mute, keyboard shortcuts, Dark/Light theme, and Windows Media Foundation audio via `audioplayers_windows`.
