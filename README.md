# lmon for macOS

A minimal macOS menu-bar companion for [lmon](https://github.com/martiyanov/lmon).

It reads `lmon --once --json` and shows the same quiet, five-segment gauges in the menu bar. The whole first-glance surface is one menu-bar item: hover it for one tooltip with every displayed indicator, click it for a compact, colour-first mini-lmon popup.

**Status: working local MVP.** Tested on macOS 27.3 (arm64) with Swift 6.4.4. Deployment target is macOS 14.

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

## Build and run

```sh
./Scripts/build-app.sh
open dist/lmon.app
```

`build-app.sh` runs `Scripts/fetch-lmon.sh` (downloads the official lmon v1.57.3 darwin archives and verifies their SHA-256 checksums), runs `swift build -c release`, joins both architectures with `lipo` into `Contents/Resources/lmon`, builds `dist/lmon.app` with the accessory-app plist, and ad-hoc signs it. For development you can run `swift run LmonMac` directly (it needs `lmon` on PATH in that case).

The app reads `--once --json --no-hints --cols <items + cols>` every 5 seconds by default. A valid JSON body is accepted even when lmon exits non-zero because of warnings/criticals.

## Design notes

The macOS layout follows the lmon concept, not a dashboard:

- a gauge is five vertical segments filled from the bottom; the state colour is the first signal;
- the popup shows colour and the shape of eight segments before the number;
- no history, sparklines, tabs or settings inside the popup; settings live in the Settings scene;
- one bar item means one tooltip and one click target for the whole group.

## Known limits / next steps

- this is an MVP, not yet notarised or distributed;
- release order: first a GitHub Release (repository remote not created yet), then Mac App Store after the sandbox audit;
- the local build is ad-hoc signed; a downloaded GitHub Release will need a Gatekeeper note until Developer ID notarization is added;
- only Esc and mouse are wired in the popup; keyboard row navigation is not implemented;
- the display supports one display's menu bar; multi-display and menu-bar overflow behaviour are untested;
- future: macOS bundle icon, notarisation, release packaging, and the Windows tray/taskbar version.
