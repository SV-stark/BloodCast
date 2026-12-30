<div align="center">

<img src="bloodcast_ui/bloodcast_icon.png" alt="BloodCast Icon" width="128" />

# BloodCast

**Native Windows podcast player inspired by [AntennaPod](https://antennapod.org/) — built with [Blood](https://blood-lang.org/) UI & Windows Media Foundation.**

![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-E11D48)
![Blood](https://img.shields.io/badge/Blood-0.0.28-9F1239)
![License](https://img.shields.io/badge/license-MIT-F43F5E)

</div>

---

**BloodCast** is a lightweight, native GPU-rendered Windows podcast app (no Electron, no WebView, no Flutter) written in **Blood `0.0.28`** (`ui`, `ui.app`, `ui.kit`, `xml`, `audio`, `http`, `html`, `fuzzy`, `cache`, `kv`, `image`, `time`) with a minimal C shim (`mf_audio.c`) for real-time **Windows Media Foundation (`IMFMediaEngine`)** HTTPS streaming and native Win32 OPML file dialogs.

## Features

- **AntennaPod-Inspired Interface**:
  - **Inbox** — Triage newly fetched episodes.
  - **Queue** — Reorderable *Up Next* playback queue (*Up / Down* & *Clear Played*).
  - **Subscriptions** — Subscribed podcasts with unread badges and per-show drill-down.
  - **Episodes** — Full library with *All / Unplayed / Downloaded / Favorites* filters.
  - **Downloads & History** — Offline audio status and recently played episodes.
  - **Episode Inspector** — Right-side show notes, metadata, Play/Pause, Queue, Download, Mark Played, and Archive controls.
- **Real-Time HTTPS Streaming**: Streams live MP3 enclosures straight from open RSS feeds via Windows Media Foundation (`IMFMediaEngine`) with automatic WinHTTP redirect resolution for multi-hop podcast CDNs (`pscrb.fm`, `podtrac`, etc.).
- **Seekable Scrubber**: Interactive `ui.kit.slider` progress bar with live position & duration readback.
- **Skip Silence**: Toggle button in the player bar and Settings with live session time-saved counter.
- **Playback Speed & Sleep Timer**: Variable speed (`0.75x`–`2.0x`) and sleep timer (`Off / 15m / 30m / 60m`).
- **Full State Persistence (`pkg/kv` + `std.json`)**: Saves subscriptions, queue order, current episode, playback positions, played/favorite/inbox/downloaded flags, speed, volume/mute, sort order, theme, and playback settings.
- **Real Offline Downloads**: Background audio downloading with `"Saving..."` status, real disk size reporting, one-click delete, and optional auto-delete after finishing.
- **Rich Show Notes & Timestamps**: Strips HTML show notes, parses real `<itunes:duration>` and `<pubDate>`, and turns `MM:SS` / `HH:MM:SS` timestamps into clickable seek buttons.
- **Volume, Play Next, Bulk Actions & Themes**: Volume slider & mute, `Play Next`, `Unsubscribe`, queue `Top`/`Up`/`Down`, `Archive All`, `Mark All Played`, episode sorting, Error/Retry banner, and `Dark`/`Light`/`System` themes.
- **Resilient Networking**: Pure Blood `pkg/http` + `tls.awslc` background worker with `schedule` exponential backoff retries, `ratelimit`, `pool`, `cache` TTL deduplication, `std.compress.gzip` RSS decompression, `std.mime`/`flac` detection, and rotating `log.File` diagnostics (`bloodcast.log`).
- **Offline Fallback**: Includes a pure Blood `pkg/audio` WAV preview synthesizer (`build_demo_wav`) when offline.
- **Custom Icon**: Crimson **`B`** icon with lower-counter play triangle and broadcast arcs (`bloodcast_ui/bloodcast.ico` & `bloodcast_icon.png`), wired directly into the window icon.

## Requirements

- **Windows 10 / 11 (x86-64)**
- **Blood `0.0.28`**
- **Clang / LLVM** (`C:\Program Files\LLVM\bin`)
- **Visual Studio 2022 Build Tools** (Windows SDK)

## Build & Run

```powershell
cd bloodcast_ui
blood pkg fetch
blood test
blood check
blood build -o bloodcast_ui.exe
Start-Process .\bloodcast_ui.exe
```

## Project Layout

```text
BloodCast/
├── bloodcast_ui/
│   ├── main.blood             # Entry point, MfAudio FFI, net_worker, runtime loop
│   ├── model.blood            # Domain types, Msg, NetJob, formatting & query helpers
│   ├── seed.blood             # Starter catalog & curated Discover list
│   ├── feeds.blood            # RSS 2.0, OPML 2.0, iTunes JSON, fuzzy search, HTML decode
│   ├── storage.blood          # pkg/kv persistence, pkg/image decoder, demo WAV synth
│   ├── state.blood            # Pure unit-testable state reducer (on)
│   ├── theme.blood            # Obsidian/crimson palette & shared UI primitives
│   ├── views.blood            # All screens, Inspector, Player Bar, Now Playing view
│   ├── bloodcast_tests.blood  # Unit test suite
│   ├── mf_audio.c             # Minimal Media Foundation + comdlg32 shim
│   ├── package.blood          # Blood 0.0.28 manifest, deps, grants & FFI link config
│   ├── package.lock           # Locked dependency graph
│   ├── bloodcast.ico          # Multi-size Windows icon (16..256)
│   └── bloodcast_icon.png     # 512x512 app icon
├── CHANGELOG.md
├── LICENSE                    # MIT License
└── README.md
```

## License

Licensed under the [MIT License](LICENSE) © 2026 SV-stark.
