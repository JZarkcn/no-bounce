<p align="center">
  <img src="Resources/AppIcon.png" width="128" alt="No Bounce icon">
</p>

<h1 align="center">No Bounce</h1>

<p align="center">
  Stop Dock icons from bouncing while you focus. One click in the menu bar.<br>
  <a href="README.zh-CN.md">中文说明（静坞）</a> · <a href="README.ja.md">日本語</a>
</p>

<p align="center">
  <img src="docs/promo/no-bounce-demo.gif" width="720" alt="No Bounce demo: a Dock icon keeps bouncing while you code and share your screen; one click on Focus stops it">
</p>

## What it does

When an app wants your attention, macOS bounces its Dock icon until you look. No Bounce turns that off while you work, and back on when you're done. It's the app version of `defaults write com.apple.dock no-bouncing -bool true`: a menu bar switch (with a schedule) instead of Terminal commands.

- **Shows the current mode in the menu bar:** 🌙 **Focus** means icons don't bounce. 🔔 **Normal** means the usual macOS behavior.
- **Switches on a schedule:** pick days and hours, for example weekdays 9:00 to 18:00. Overnight ranges work too.
- **Follows Do Not Disturb (macOS 26+):** a one-time Shortcuts automation switches No Bounce when a Focus turns on or off. The app walks you through it.
- **Has URL commands:** `open nobounce://on`, `off`, `toggle` and `settings` work from Terminal, Raycast, Alfred or Shortcuts.
- **Stays out of the way:** no Dock icon, no ⌘Tab entry, no network access, no tracking.
- **Speaks English, Simplified Chinese and Japanese:** it follows your system language, and you can change it in Settings. Every sentence lives in one table, so adding a language is one more column (see [Translating](#translating)).

Badges and notifications still arrive as usual. Only the bounce stops.

## Install

1. Download `NoBounce-<version>.dmg` from [Releases](../../releases) and drag **No Bounce** to Applications.
2. The first time you open it, macOS will say it can't verify the app, because No Bounce is signed with a free Apple developer account, not a paid Developer ID, so Apple hasn't notarized it. Click **Done**, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only need to do this once.

   If you're comfortable with Terminal, this does the same thing:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/No Bounce.app"
   ```

Requires macOS 13 or later. Universal binary (Apple silicon and Intel).

## How it works

There's no magic. No Bounce flips a Dock setting that macOS has had since at least 2009, then restarts the Dock so it takes effect:

```bash
defaults write com.apple.dock no-bouncing -bool true   # Focus
defaults delete com.apple.dock no-bouncing             # Normal
killall Dock                                           # macOS restarts the Dock right away
```

What that means in practice:

- **The Dock blinks for about a second when you switch.** Open windows and Spaces aren't affected. An open Launchpad or Mission Control closes.
- **Switching back deletes the setting** instead of writing `false`, so your Mac goes back to its real default.
- **The Dock setting is the only source of truth.** If you change it in Terminal, the menu bar catches up within 5 seconds.
- **Focus also stops the bounce when an app opens** (`launchanim`). This is on by default. You can turn it off in the menu or in Settings.

`no-bouncing` isn't documented by Apple. It has worked for many years, but a future macOS could change it.

## Settings

| General | Schedule | Focus link |
|---|---|---|
| <img src="docs/screenshots/en/settings-general.png" width="260" alt="General settings"> | <img src="docs/screenshots/en/settings-schedule.png" width="260" alt="Schedule settings"> | <img src="docs/screenshots/en/settings-focus.png" width="260" alt="Focus link settings"> |

## Build from source

Needs Xcode 16 or later. Open `NoBounce.xcodeproj` and press Run, or from Terminal:

```bash
git clone <this repo> && cd <repo folder>
scripts/build-app.sh            # builds "build/No Bounce.app" (Release, universal) and NoBounce.zip
scripts/build-app.sh --install  # also copies it to /Applications and opens it
```

The project signs with the author's free developer team. Use your own with `TEAM=<your team ID> scripts/build-app.sh`, or `TEAM=- scripts/build-app.sh` to sign for this Mac only. In Xcode, pick your team under Signing & Capabilities.

To build the DMG:

```bash
python3 -m venv .venv-dmg && .venv-dmg/bin/pip install dmgbuild   # once
scripts/build-app.sh && DMGBUILD=.venv-dmg/bin/dmgbuild scripts/build-dmg.sh
```

The app is about 1,000 lines of Swift with no dependencies. A Debug build renders every window to PNG: `"No Bounce.app/Contents/MacOS/NoBounce" --snapshot <dir> -AppleLanguages "(ja)"`.

## Translating

Every sentence the app shows is one row in [`Localization/Strings.csv`](Localization/Strings.csv): a key, a note on where it appears, then one column per language. [`Localization/Terms.csv`](Localization/Terms.csv) fixes the key words (Focus = 专注 = 集中, Do Not Disturb = 勿扰 = おやすみモード …), and the check fails if a sentence uses a term differently.

1. Add a column headed with the language code (`ko`, `fr`, `de`, `zh-Hant` …) to both tables and fill it in. Empty cells show English.
2. Add the code to `CFBundleLocalizations` in `Resources/Info.plist`, to `knownRegions` in the Xcode project, and to `L10n.languages`.
3. Run `python3 scripts/localize.py`. It writes the `.lproj` files and the Swift accessors; every build runs it with `--check`.

## Uninstall

```bash
pkill -x NoBounce; rm -rf "/Applications/No Bounce.app"
defaults delete com.apple.dock no-bouncing 2>/dev/null
defaults delete com.apple.dock launchanim 2>/dev/null
defaults delete sg.jzarkcn.nobounce 2>/dev/null
killall Dock
```

## Support

No Bounce is free and open source. If it saves you some focus, you can [buy me a coffee](https://buymeacoffee.com/jzarkcn.sg).

## License

[MIT](LICENSE). Mac, macOS and Dock are trademarks of Apple Inc. No Bounce isn't affiliated with Apple.
