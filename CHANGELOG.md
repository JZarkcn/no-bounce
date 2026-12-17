# Changelog

## 0.6.0

- Japanese, alongside English and Simplified Chinese. Pick it in Settings or follow the system language.
- All text now lives in one table (`Localization/Strings.csv`) with a term list (`Localization/Terms.csv`). Adding a language is one more column; every build checks that the tables, the code and the translations of key terms agree.
- Built with Xcode (`NoBounce.xcodeproj`) instead of Swift Package Manager.
- Signed with an Apple Developer ID and notarized by Apple. No Bounce now opens like any other app: no more approving it in Privacy & Security.
- Simpler DMG: drag to Applications, then open. The approval guide is gone.
- New bundle id `sg.jzarkcn.nobounce`. Settings from 0.5 move over on first launch. If you used Open at login, turn it on again in Settings.
- The install guide in the DMG is in English, Chinese and Japanese.

## 0.5.0 — first public release

- New name: **No Bounce** (Chinese: 静坞). Links that use the old `stilldock://` and `dockfocus://` schemes still work, and settings from older versions carry over on first launch.
- Menu bar switch between Focus (no bouncing) and Normal.
- Schedule: switch automatically on chosen days and hours, overnight ranges included.
- Focus link: a step-by-step guide to a Shortcuts automation that follows Do Not Disturb (macOS 26+).
- URL commands: `nobounce://on`, `off`, `toggle`, `settings`.
- Focus also stops the bounce when an app opens (on by default).
- The menu has quick switches for that option and for click-to-switch.
- English and Simplified Chinese, following the system language or set in Settings.
- Welcome window on first launch.
- DMG with an install window and a guide for opening an app that isn't signed with a Developer ID.

Known limits:

- The app isn't signed with an Apple Developer ID, so macOS asks you to approve it once in Privacy & Security.
- The DMG install window and guide are in Chinese only for now.
