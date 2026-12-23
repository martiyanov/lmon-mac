# lmon for macOS

A minimal macOS menu-bar companion for [lmon](https://github.com/martiyanov/lmon).

It reads `lmon --once --json` and shows the same quiet, five-segment gauges in the menu bar. The whole first-glance surface is one menu-bar item: hover it for one tooltip with every displayed indicator, click it for a compact, colour-first mini-lmon popup.

**Status: v0.1.0 — first public release.** The same 0.1.0 build was submitted to the Mac App Store for review on 23 December 2026 (App Store ID 6851254412; Waiting for Review). Tested on macOS 27.3 (arm64) with Swift 6.4.4. Deployment target is macOS 14. Universal arm64 + x86_64.

![lmon menu-bar popup](docs/popup.png)

## What works

- menu-bar gauges for any number of lmon columns from `items` (default `CM`: CPU + memory);
- **lmon 1.57.3 is bundled inside the app** as a universal arm64 + x86_64 helper — no separate Homebrew/CLI install is needed;
- **one** hit target and **one** hover tooltip for the entire group: `CPU: 34% (ok) · MEM: 71% (ok) — click for details`;
- click opens a single-column mini-lmon popup: colour → shape (eight segments) → digits;
- all eight standard metrics by default (`cols = NGCLMTUS`): NET, GTW, CPU, RUN, MEM, C°, DSK, SWP;
- summary line: all good / warnings / critical;
- missing sensor is `·` and no reply is `...`, not a fake zero;
- `Esc` closes the popup; Settings has an explicit Quit button;
- Settings window (⌘,):
  - **Indicators (items)** — one column letter per bar indicator; `CM`, `CLM`, `NGCLMTUS` are examples;
  - **Columns (cols)** — order of the popup rows;
  - **Refresh** — 1–60 seconds, default 5.
- settings are stored in `UserDefaults` for bundle id `com.martiyanov.lmon` and persist across launches;
- `lmon →` opens the full TUI in Terminal through a small `.command` file in `~/Library/Application Support/lmon-mac/`;
- the app has no Dock icon (`LSUIElement`).

## Requirements

- macOS 14 or newer.
- No separate [lmon](https://github.com/martiyanov/lmon) install is needed: the app bundle contains lmon 1.57.3 in `Contents/Resources/lmon` (universal arm64 + x86_64).
- The app prefers the bundled helper. For development (`swift run`) it falls back to `LMON_BIN`, `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin`, and `~/.local/bin`. The same `--once --json --cols` contract as the Omarchy plugin is used.

## Install from GitHub Release

Download `lmon-0.1.0-macOS-universal.zip` from [Releases](https://github.com/martiyanov/lmon-mac/releases), unzip it, drag `lmon.app` to `/Applications`, and open it. lmon appears in the menu bar: hover for one tooltip with all displayed metrics, click for the mini-lmon popup.

The GitHub v0.1.0 build is **ad-hoc signed and not notarised**. On first launch Gatekeeper may block it: right-click `lmon.app` → **Open** → **Open** (on newer macOS: System Settings → Privacy & Security → **Open Anyway**). Do not disable Gatekeeper globally.

The Mac App Store version was submitted for review on 23 Dec 2026 (Waiting for Review). See [AppStore/README.md](AppStore/README.md) for the sandbox build: app-sandbox + network.client/server, a nested helper app (`com.martiyanov.lmon.helper`), no CPU-temperature column in the default App Store columns because AppleSMC is blocked in the sandbox.

## Build and run

```sh
./Scripts/build-app.sh
open dist/lmon.app
```

`package-release.sh` builds the app, zips `lmon.app` without AppleDouble entries and writes a matching `.sha256` file.

`build-app.sh` runs `Scripts/fetch-lmon.sh` (downloads the official lmon v1.57.3 darwin archives and verifies their SHA-256 checksums), builds the app for arm64 and x86_64 with `swift build --triple`, joins both app and lmon architectures with `lipo`, copies `Assets/AppIcon.icns`, builds `dist/lmon.app` with the accessory-app plist, and ad-hoc signs it. For development you can run `swift run LmonMac` directly (it needs `lmon` on PATH in that case).

The app reads `--once --json --no-hints --cols <items + cols>` every 5 seconds by default. A valid JSON body is accepted even when lmon exits non-zero because of warnings/criticals.

## Design notes

The macOS layout follows the lmon concept, not a dashboard:

- a gauge is five vertical segments filled from the bottom; the state colour is the first signal;
- the popup shows colour and the shape of eight segments before the number;
- no history, sparklines, tabs or settings inside the popup; settings live in the Settings scene;
- one bar item means one tooltip and one click target for the whole group.

## Known limits / next steps

- this is an early public release (v0.1.0), ad-hoc signed and not notarised;
- the v0.1.0 GitHub Release needs a Gatekeeper note until Developer ID notarization is added;
- Mac App Store version 0.1.0 is Waiting for Review (submitted 23 Dec 2026); the App Store build runs sandboxed and omits C° by default;
- only Esc and mouse are wired in the popup; keyboard row navigation is not implemented;
- the display supports one display's menu bar; multi-display and menu-bar overflow behaviour are untested;
- future: Developer ID notarisation and the Microsoft Store version (later).
