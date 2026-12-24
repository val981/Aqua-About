# Aqua About

A recreation of the Mac OS X Snow Leopard (10.6) "About This Mac" window for modern Macs, written in Swift with AppKit.

**Signed with a Developer ID and notarized by Apple.**

<p align="center">
  <img src="screenshot.png" alt="Aqua About window on an Apple Silicon Mac" width="410">
</p>

## Features

- The classic Aqua look: brushed title bar, traffic-light buttons and glossy push buttons
- macOS version, processor, memory and startup disk
- Two additions to the original: **Storage** (available and total space) and **Displays** (main display name)
- **Software Update...** opens the Software Update settings
- **More Info...** opens System Information
- Keyboard shortcuts: ⌘W (close), ⌘M (minimize), ⌘Q (quit)

## Requirements

- Apple Silicon Mac (arm64)
- macOS 15 Sequoia or later

## Installation

1. Download `AquaAbout.dmg` from the [latest release](../../releases/latest).
2. Open it and drag **Aqua About** into the **Applications** folder.
3. Launch the app. On first launch, macOS asks you to confirm opening an app downloaded from the internet.

## Languages

English, French, German, Italian, Spanish, Simplified Chinese and Traditional Chinese.
The app follows your system language preferences. If none of them is supported, it is displayed in French.

## Building from source

You need Xcode or the Xcode Command Line Tools.

```bash
./build.sh
open "build/Aqua About.app"
```

You can also open `Aqua About.xcodeproj` in Xcode and press ⌘R.

Local builds are not notarized. `release.sh` signs and notarizes the app; it requires your own
Developer ID certificate and a `notarytool` keychain profile, so edit `IDENTITY` and `PROFILE` first.

To try a specific language:

```bash
open -n "build/Aqua About.app" --args -AppleLanguages '(de)'
```

## Privacy

Aqua About reads system information locally. It does not collect or send any data.

## Disclaimer

This is an independent project, not affiliated with or endorsed by Apple.
Apple, Mac, macOS, Mac OS X and the Apple logo are trademarks of Apple Inc.
Notarization is an automated security check and does not imply Apple's endorsement.
