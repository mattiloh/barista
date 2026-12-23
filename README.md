<img src="docs/icon.png" width="128" alt="Barista app icon">

# Barista

A small menu bar app that keeps your Mac awake for 1 to 8 hours, for example while coding agents, builds or downloads are running.

![The menu bar mug when off, and with 8 hours, 4 hours, 1 hour and 15 minutes left](docs/menu-bar.png)

The mug works like a battery icon. A full mug is 8 hours, and the time left is shown next to it: hours (rounded up), then minutes during the last hour. An empty mug without steam means Barista is off and your Mac sleeps as usual.

## Install

You need an Apple Silicon Mac with macOS 13 or newer.

1. Download the `.dmg` from the [latest release](https://github.com/mattiloh/barista/releases/latest), open it and drag Barista to Applications.
2. Open Barista. macOS will say it can't verify the app, because it isn't signed with an Apple developer certificate. Close that message, go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You only need to do this once.

If you'd rather not run an unverified download, [build it yourself](#build-from-source).

## Use

Click the mug and pick how long to stay awake. Picking another time starts the countdown again from now.

- **Turn Off** ends the session early.
- **Keep Display On Too** also stops the screen from turning off. Without it, the screen can go dark while your Mac keeps working.
- **Launch at Login** starts Barista with your Mac.
- **Quit Barista** ends the session and restores normal sleep.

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
