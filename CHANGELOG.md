# Changelog

All notable changes to Fanwise are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions match the [GitHub releases](https://github.com/Kombuchelada/fanwise/releases), where the downloads and their checksums are.

## [Unreleased]

## [1.3.1] - 2026-12-22

### Fixed

- Fans stuck at full speed while the Mac sleeps or sits cool. Waking from sleep, a Mac's clock can run minutes or hours ahead until macOS sets it back. With a curve active, Fanwise took the backward step as negative time and sped the fans up instead of slowing them, then kept them at full speed through later wakes until it had been awake long enough to work it off, or until you chose a curve again.

## [1.3] - 2026-12-07

### Added

- Automatic updates. Fanwise checks for new versions in the background (Settings › General › **Check for updates automatically**) and offers them in its menu; **Check for Updates…** checks right away. Updates are signed, and the helper and your curve carry over without asking again.

### Changed

- The app is now called Fanwise (formerly Fan Control), and the project lives at [github.com/Kombuchelada/fanwise](https://github.com/Kombuchelada/fanwise) with its website at [kombuchelada.github.io/fanwise](https://kombuchelada.github.io/fanwise/). Downloads are `Fanwise.zip` and `Fanwise.pkg`, and the Homebrew cask is `fanwise`. The app's bundle identifier is now `io.github.kombuchelada.fanwise` and its helper's `io.github.kombuchelada.fanwise.helper`, so macOS lists Fanwise separately in **Login Items & Extensions**.
- Moving over from Fan Control: the first time Fanwise opens, it brings over your fan curve and menu bar setting. It then quits the old app and, after asking, moves it to the Trash, so that two helpers never drive the fans at once; until then macOS controls the fans. When macOS won't let it (the installer package's copy is protected), Fanwise shows the old app in Finder for you to drag to the Trash, and takes over as soon as it's gone. Once the old app is gone, Fanwise adds itself to your login items and restores your curve. The installer package removes the old app for you.

## [1.2] - 2026-12-06

### Changed

- The fan helper now ships inside the app, and macOS manages it. The first time you choose a curve, Fan Control asks you to turn it on in **System Settings › General › Login Items & Extensions › Allow in the Background**. It no longer copies a helper into `/Library` or asks for your password to update it: the helper is updated with the app.
- Updating from 1.1.1 or earlier removes the old helper. The installer package does it for you; when you replace the app by hand, Fan Control asks for your password once. Until you allow the new helper, the fans stay under macOS's control.
- **Uninstall…** in Settings › General unregisters the helper, and Fan Control leaves Allow in the Background.

### Added

- Continuous integration on GitHub Actions: every pull request and push to `main` checks formatting, builds every product, runs the tests and assembles the app.
- `swift format` configuration (`.swift-format`) and `scripts/format.sh [--check]`.
- This changelog and a security policy (`SECURITY.md`).

## [1.1.1] - 2026-12-06

### Added

- `fanctl watch` logs temperatures and each fan's mode, target and speed with timestamps, including across sleep, for diagnosing fan behavior.

### Fixed

- Fans roaring to full speed while the Mac sleeps. With a curve active, a Mac left asleep with the lid open (screen off, locked) ran its fans at full speed for a few seconds every few minutes through the night. Each time the Mac woke briefly for background work, its temperature sensors read nothing for a moment, and Fan Control took that as a reason to fail safe at full speed. It now keeps the fans at their current speed through gaps in the readings of up to 10 seconds, and still runs them at full speed if temperatures stay unreadable longer.

## [1.1] - 2026-11-20

### Added

- Faster top speed on the 16-inch MacBook Pro (2019). The fans can spin well past the maximum macOS uses. Full Speed now runs them at about 7,600 and 7,040 rpm instead of 5,300 and 4,900.
- Quiet for Siri. When Siri opens, the fans drop to their minimum for a few seconds, as they do without Fan Control, then return to your curve. Above 90 °C they don't pause.

### Changed

- Retuned curves. Quiet, Balanced and Performance run as before at everyday temperatures, then climb into the extra speed when the Mac gets hot: Performance from 75 °C, Balanced from 89 °C and Quiet from 93 °C.
- Other Macs keep the maximum speed macOS lists for their fans. Their curves reach that maximum at slightly lower temperatures than before and are otherwise unchanged.
- Running fans faster than macOS does is louder and may wear them sooner. Choose **Automatic** to stay within the speeds macOS uses.

### Fixed

- Fans stuck at minimum after opening Siri. With a curve active, opening Siri dropped both fans to their minimum speed and Fan Control never brought them back, even as the Mac heated up. Under Full Speed they stayed there until you chose a curve again.

## [1.0.2] - 2026-11-20

### Added

- An installer, `Fan-Control.pkg`, signed and notarized. It puts Fan Control in Applications, installs the fan helper with the one administrator password it asks for, and opens the app.

### Changed

- On a Mac with several users, each user can run Fan Control with their own curve. The fans follow the choice of the user at the screen; with nobody at the screen, they follow the most recent choice. When one user quits Fan Control or logs out, the fans switch to what the remaining users chose, and return to Automatic once nobody wants a curve.

### Fixed

- Fans dropping to Automatic on a Mac with several users. If Fan Control was running in two user accounts, quitting it or logging out in one account returned the fans to Automatic, even though the other account's Fan Control still showed its curve.

## [1.0.1] - 2026-11-20

### Changed

- Releases are signed with a Developer ID and notarized by Apple, so macOS opens the app after the usual "downloaded from the internet" confirmation, with no trip to Privacy & Security.
- macOS can list the helper under Fan Control in Login Items, instead of under the developer's name.

### Security

- The fan control helper only accepts connections from apps signed by the same developer.

## [1.0] - 2026-11-20

### Added

- The first release: a native macOS menu bar app for choosing how an Intel Mac's fans respond to heat.
- Fan curves: Automatic (macOS decides), Quiet, Balanced, Performance and Full Speed. Each curve sets the fan speed for each temperature and how quickly the fans respond, so brief load spikes don't make them surge.
- Live readings: CPU and graphics temperatures and each fan's speed, in the menu and in Settings, with a chart of every curve against the current temperature.
- Safety: above 90 °C every curve ramps toward full speed; if no temperature can be read, the fans run at full speed; the fans return to automatic control when the app quits or crashes, and at every boot.

[Unreleased]: https://github.com/Kombuchelada/fanwise/compare/v1.3.1...HEAD
[1.3.1]: https://github.com/Kombuchelada/fanwise/compare/v1.3...v1.3.1
[1.3]: https://github.com/Kombuchelada/fanwise/compare/v1.2...v1.3
[1.2]: https://github.com/Kombuchelada/fanwise/compare/v1.1.1...v1.2
[1.1.1]: https://github.com/Kombuchelada/fanwise/compare/v1.1...v1.1.1
[1.1]: https://github.com/Kombuchelada/fanwise/compare/v1.0.2...v1.1
[1.0.2]: https://github.com/Kombuchelada/fanwise/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/Kombuchelada/fanwise/compare/v1.0...v1.0.1
[1.0]: https://github.com/Kombuchelada/fanwise/releases/tag/v1.0
