# lmon for macOS

A minimal macOS menu-bar companion for [lmon](https://github.com/martiyanov/lmon).

It reads `lmon --once --json` and shows the same quiet, five-segment gauges in the menu bar. The whole first-glance surface is one menu-bar item: hover it for one tooltip with every displayed indicator, click it for a compact, colour-first mini-lmon popup.

**Status: working local MVP.** Tested on macOS 27.3 (arm64) with Swift 6.4.4. Deployment target is macOS 14.

![lmon menu-bar popup](docs/popup.png)

## What works

- menu-bar gauges for any number of lmon columns from `items` (default `CM`: CPU + memory);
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
- [lmon](https://github.com/martiyanov/lmon) **1.57.3 or newer** installed and working:
  - the app looks for `lmon` in `LMON_BIN`, `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin`, and `~/.local/bin`;
  - Homebrew: `brew install martiyanov/tap/lmon`;
  - the same `--once --json --cols` contract as the Omarchy plugin is used.

## Build and run

```sh
./Scripts/build-app.sh
open dist/lmon.app
```

`build-app.sh` runs `swift build -c release`, builds `dist/lmon.app` with the accessory-app plist, and ad-hoc signs it. For development you can run `swift run LmonMac` directly.

The app reads `--once --json --no-hints --cols <items + cols>` every 5 seconds by default. A valid JSON body is accepted even when lmon exits non-zero because of warnings/criticals.

## Design notes

The macOS layout follows the lmon concept, not a dashboard:

- a gauge is five vertical segments filled from the bottom; the state colour is the first signal;
- the popup shows colour and the shape of eight segments before the number;
- no history, sparklines, tabs or settings inside the popup; settings live in the Settings scene;
- one bar item means one tooltip and one click target for the whole group.

## Known limits / next steps

- this is an MVP, not yet notarised or distributed;
- Mac App Store release is on the lmon backlog; the main prerequisite is a sandbox audit and bundling lmon inside the app;
- `lmon-mac` has no repository remote yet;
- only Esc and mouse are wired in the popup; keyboard row navigation is not implemented;
- the display supports one display's menu bar; multi-display and menu-bar overflow behaviour are untested;
- future: macOS bundle icon, notarisation, release packaging, and the Windows tray/taskbar version.
