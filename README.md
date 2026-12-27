<div align="center">

<img src="bloodcast_ui/bloodcast_icon.png" alt="BloodCast Icon" width="128" />

# BloodCast

**Native Windows podcast player inspired by [AntennaPod](https://antennapod.org/) — built with Blood UI & Windows Media Foundation.**

![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-E11D48)
![Blood](https://img.shields.io/badge/Blood-0.0.24-9F1239)
![License](https://img.shields.io/badge/license-MIT-F43F5E)

</div>

---

BloodCast ships two native Windows desktop implementations side by side (no Electron, no WebView):

1. **`bloodcast_ui/` — Pure Blood UI Edition (Primary)**
   Built with the [Blood](https://blood-lang.org/) programming language (`ui`, `ui.app`, `ui.kit`, `xml`, `audio`, `http`) plus a minimal C shim (`mf_audio.c`) for real-time **Windows Media Foundation (`IMFMediaEngine`)** HTTPS streaming.
2. **`lib/` + `windows/` — Flutter Windows Edition**
   Full-featured native Flutter desktop client with live iTunes Search API discovery, OPML import/export, offline episode downloads, clickable show-note timestamps, and Podlove chapter jumping.

## Features (Blood UI Edition)

- **AntennaPod-Inspired Layout**: Inbox, Queue (with Up/Down reorder & Clear Played), Subscriptions (unread counts + drill-down), Episodes (*All / Unplayed / Downloaded / Favorites* filters), Downloads, History, and Settings.
- **Real-Time HTTPS Streaming**: Streams live MP3 enclosures straight from open RSS feeds via Windows Media Foundation (`IMFMediaEngine`) with automatic WinHTTP redirect resolution for multi-hop podcast CDNs.
- **Seekable Scrubber**: Interactive `ui.kit.slider` progress bar with live position & duration readback.
- **Skip Silence**: Toggle button in the player bar and Settings with live session time-saved counter.
- **Speed & Sleep Timer**: Variable playback speed (`0.75x`–`2.0x`) and sleep timer (`Off / 15m / 30m / 60m`).
- **Offline Fallback**: Includes a pure Blood `pkg/audio` WAV preview synthesizer (`build_demo_wav`) when offline.
- **Custom Icon**: Crimson **`B`** icon with lower-counter play triangle and broadcast arcs (`bloodcast_ui/bloodcast.ico` & `bloodcast_icon.png`).

## Building & Running

### Blood UI Edition (`bloodcast_ui/`)

Requirements:
- **Blood `0.0.24`** on Windows x86-64
- **Clang / LLVM** (`C:\Program Files\LLVM\bin`)
- **Visual Studio 2022 Build Tools** (Windows SDK)

```powershell
cd bloodcast_ui
blood pkg fetch
blood test
blood check
blood build -o bloodcast_ui.exe
Start-Process .\bloodcast_ui.exe
```

### Flutter Windows Edition (repo root)

Requirements:
- **Flutter 3.x** with Windows desktop enabled
- **Visual Studio 2022 Build Tools**

```powershell
flutter pub get
flutter test
flutter build windows --release
```

## Project Layout

```text
BloodCast/
├── bloodcast_ui/
│   ├── main.blood           # Blood UI app, state, views, RSS parser, tests
│   ├── mf_audio.c           # Windows Media Foundation + WinHTTP + icon shim
│   ├── package.blood        # Blood manifest, deps, and FFI link config
│   ├── bloodcast.ico        # Multi-size Windows icon (16..256)
│   └── bloodcast_icon.png   # 512x512 app icon
├── lib/                     # Flutter Windows edition source
├── test/                    # Flutter unit tests
├── windows/                 # Flutter Win32 runner (uses bloodcast.ico)
├── CHANGELOG.md
├── LICENSE                  # MIT License
└── README.md
```

## License

Licensed under the [MIT License](LICENSE) © 2026 SV-stark.
