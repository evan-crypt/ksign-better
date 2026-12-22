<div align="center">

<img src="docs/logo.png" width="128" alt="Ksign Better logo: a K made from a fountain pen and its ink">

# Ksign Better

Sign and install IPAs right on your iPhone or iPad, with pride themes and a pixel cat.

[![Latest release](https://img.shields.io/github/v/release/evan-crypt/ksign-better?style=for-the-badge&label=Release&color=9f6bff)](https://github.com/evan-crypt/ksign-better/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/evan-crypt/ksign-better/total?style=for-the-badge&label=Downloads&color=ff86c3)](https://github.com/evan-crypt/ksign-better/releases)
[![Build](https://img.shields.io/github/actions/workflow/status/evan-crypt/ksign-better/build.yml?branch=main&style=for-the-badge&label=Build)](https://github.com/evan-crypt/ksign-better/actions/workflows/build.yml)
[![License](https://img.shields.io/github/license/evan-crypt/ksign-better?style=for-the-badge&label=License&color=3d86ff)](LICENSE)

**[Download the IPA](https://github.com/evan-crypt/ksign-better/releases/latest/download/Ksign.ipa)** · [All releases](https://github.com/evan-crypt/ksign-better/releases) · [Report a bug](https://github.com/evan-crypt/ksign-better/issues)

<img src="docs/icons.png" width="620" alt="Eight pride versions of the app icon">

</div>

## What it is

Ksign Better is a fork of [Ksign](https://github.com/Nyasami/Ksign), which is itself built on [Feather](https://github.com/claration/Feather). It keeps everything Ksign does and adds more ways to get apps in, sign them and make the app yours.

You need iOS or iPadOS 16 or later, and your own signing certificate (a `.p12` and a `.mobileprovision`). None is included.

## Features

### Get apps in
- Built-in browser that remembers your logins and catches IPA downloads and install links
- Wi-Fi transfer: open a page on your computer, type the code, drop your files
- Open IPAs and tweaks from Telegram, Files, Safari and other apps
- AltStore-style sources, with favorites pinned to the top

### Sign and install
- Sign one app or a whole batch, then install them all in one go
- Tweaks library with an auto-add switch for each tweak
- Fix for the broken file picker in signed apps
- Custom name, bundle ID, icon, entitlements and more
- Signing history, and a warning before your certificate expires

### Keep things safe
- Back up and restore the data of your signed apps ([limits below](#app-data-backup))
- Back up your settings and sources
- Face ID lock with no passcode fallback
- Update checks inside the app

### Make it yours
- Rainbow, Bisexual, Trans, Pansexual, Lesbian, Nonbinary, Asexual, Progress and Femboy themes
- Matching app icons for most of them
- Pixel pets that walk around the screen
- :3 mode, confetti and animations, all optional

## Install

1. Download [`Ksign.ipa`](https://github.com/evan-crypt/ksign-better/releases/latest/download/Ksign.ipa).
2. Sign and install it with the signing app or computer tool you already use.
3. Open Ksign and add your certificate in **Settings > Certificates**.

To update later, go to **Settings > Updates**. Sign the new version with the same certificate and bundle ID so it installs over the old one and keeps your data.

## Links for websites

| Link | What it does |
| --- | --- |
| `ksign://source/https://example.com/repo.json` | Adds a source |
| `ksign://install/https://example.com/app.ipa` | Downloads an app to the Library |
| `ksign://sign/https://example.com/app.ipa` | Downloads an app and opens the signing screen |

Only `https://` addresses work. Nothing is signed until you tap the button.

## App data backup

iOS decides which apps' data can be read, so this doesn't work for every app.

| How the app was signed | What gets backed up |
| --- | --- |
| Development certificate (`get-task-allow`) | All data |
| Any certificate, with iTunes File Sharing turned on | Documents only |
| Anything else, including App Store apps | Nothing |

It also needs a pairing file and a WireGuard loopback, the same setup as the idevice install method:

1. Go to **Settings > App Data Backup > Connection Setup** and import your pairing file.
2. Get [WireGuard](https://apps.apple.com/app/wireguard/id1441195209), then tap **Add Tunnel to WireGuard** and pick it in the share sheet.
3. Turn the Ksign tunnel on, go back to Ksign and tap **Test Connection**.

The tunnel stays on your device and only works while Ksign is open. LocalDevVPN is no longer on the App Store, but it still works if you have it. Logins saved in the keychain can't be copied, so you may have to sign in again after restoring.

## Build it yourself

You need a Mac with Xcode 26.

```sh
git clone --recursive https://github.com/evan-crypt/ksign-better
cd ksign-better
make -C FilePickerFixer build/FilePickerFixer.dylib CFLAGS="-fobjc-arc -Os -Wall"
make
```

The unsigned IPA ends up in `packages/Ksign.ipa`. No Mac? Fork the repo and turn on GitHub Actions: every push builds an IPA, and pushes to `main` publish a release.

## Help

Open an [issue](https://github.com/evan-crypt/ksign-better/issues) for bugs and ideas. Include your iOS version, your Ksign build number (**Settings > Updates**) and the steps that cause the problem.

## Credits

- [Nyasami](https://github.com/Nyasami/Ksign) for Ksign
- [claration](https://github.com/claration/Feather) for Feather
- [Zsign](https://github.com/khcrysalis/Zsign-Package) for the signing engine
- [idevice](https://github.com/jkcoxson/idevice) for talking to the device
- [FilePickerFixer](https://github.com/VoidyWay/FilePickerFixer) by VoidyWay (AGPL-3.0)

Ksign Better is [GPL-3.0](LICENSE). Only download it from this repository. Copies on other sites may have been changed.
