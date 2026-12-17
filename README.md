<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/YoTweaksIcon.png" alt="YoTweaks" width="112" height="112">
</p>

<h1 align="center">YoTweaks</h1>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-26.0%2B-black?logo=apple" alt="Platform">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift" alt="SwiftUI">
  <img src="https://img.shields.io/badge/license-GPLv3-blue" alt="License">
</p>

YoTweaks is an iOS customization toolbox for iOS 26.0 and later. It provides custom app icons and themes, animated wallpapers, Lock Screen passcode themes, Home Screen presets, badges, status-bar controls, hidden system tweaks, device restriction switches, Wallet artwork tools and automatic backups.

## Features

- Custom app icons, icon themes and Home Screen presets
- Animated wallpaper and PosterBoard `.tendies` tools
- Lock Screen passcode artwork themes
- Configuration profile and hidden preference editors
- App badge and status-bar customization
- Camera, Wallet card-face and call-recording tone tools
- SpringBoard refresh, Siri Shortcuts and Control Center integrations
- English, Arabic, Chinese, Japanese and Brazilian Portuguese interfaces
- Automatic backups and restore tools

## Install

Download an IPA from the repository releases and sideload it with SideStore, AltStore, LiveContainer or another signing method. On first launch, open **Tools → Access → Set Up Access** and choose a folder under **On My iPhone** in Files. YoTweaks uses the folder access token; it does not read the folder contents.

Some features depend on the iOS version, device and signing profile. Back up your device before changing system files. Changes are unofficial and can affect SpringBoard, Wallet or call recording; use them only on a device you own.

## Development

The project uses XcodeGen and Swift Package Manager. Generate the project with `xcodegen generate`, then open `YoTweaks.xcodeproj` in Xcode. The GitHub Actions workflow builds an unsigned IPA on macOS runners.

### Codemagic

The repository includes [`codemagic.yaml`](codemagic.yaml). Add the repository to Codemagic, select the `yotweaks-ipa` workflow and start a build. The workflow installs XcodeGen, regenerates the Xcode project, resolves ZIPFoundation, builds the Release app for `iphoneos` arm64 and publishes `YoTweaks_*.ipa` as a build artifact. This workflow intentionally disables code signing, matching the existing project configuration; sign or sideload the resulting IPA with the method appropriate for your device.

## Legal notices

YoTweaks is distributed under the GNU GPL v3. The complete license is in [`LICENSE`](LICENSE). Required third-party notices are preserved in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
