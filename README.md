<img src="docs/icon.png" width="128" alt="Barista app icon">

# Barista

**Coffee for your Mac, so it doesn't fall asleep during long agent runs.**

<img src="docs/mug.gif" width="320" alt="The menu bar mug draining from 8 hours to empty">

A tiny menu bar app that keeps your Mac awake for 1 to 24 hours. Click the mug, pick a time, and let your agents work.

## Install

You need an Apple Silicon Mac with macOS 13 or newer.

1. Download the `.dmg` from the [latest release](https://github.com/mattiloh/barista/releases/latest), open it and drag Barista to Applications.
2. Open Barista. macOS will say it can't verify the app, because it isn't signed with an Apple developer certificate. Close that message, go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You only need to do this once.

If you'd rather not run an unverified download, [build it yourself](#build-from-source).

## Good to know

- **Closing the lid of a MacBook still puts it to sleep.** Barista only prevents sleep caused by inactivity.
- **No mug in the menu bar?** If the menu bar is full, macOS hides icons behind the notch. Quit another menu bar app to make room, then hold ⌘ and drag the mug further to the right.

## Build from source

You need the Xcode Command Line Tools (`xcode-select --install`). There are no other dependencies.

```sh
git clone https://github.com/mattiloh/barista.git
cd barista
./build.sh install
```

| Command | What it does |
|---|---|
| `./build.sh` | Builds `build/Barista.app` |
| `./build.sh install` | Builds, copies to `/Applications` and launches. This ends a running session. |
| `./build.sh dmg` | Builds a `.dmg` to share |
| `./build.sh test` | Runs the tests. A second mug appears in the menu bar for a moment. |

## How it works

Barista holds a macOS power assertion, the same mechanism as the built-in `caffeinate` command. The assertion has its own timeout, so macOS releases it at the end time even if Barista stops responding, and as soon as Barista quits. To see it, run `pmset -g assertions`.
