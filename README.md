
> This project is a non-commercial source-code derivative of [SideInstaller by FrizzleM](https://github.com/FrizzleM/SideInstaller). Original license and required attribution are preserved in LICENSE.md.

<div align="center">

<img src="bookinstaller-logo.jpg" alt="BookInstaller — generated white drill on yellow background" width="148" />

# BookInstaller

**Install and manage iOS apps on-device, with tools for pairing, signing, app management and more.**

[![Source code](https://img.shields.io/badge/Source%20code-BookInstaller-FFCD00?style=for-the-badge&labelColor=111111)](https://github.com/snowDNS/BookI-installer-/)
[![Version](https://img.shields.io/badge/version-2.4.1-FFCD00?style=for-the-badge&labelColor=111111)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/platform-iOS-lightgrey?style=for-the-badge&logo=apple)](#requirements)
[![License](https://img.shields.io/badge/license-Custom-orange?style=for-the-badge)](LICENSE.md)
[![Build IPA](https://github.com/snowDNS/BookI-installer-/actions/workflows/build-ipa.yml/badge.svg)](https://github.com/snowDNS/BookI-installer-/actions/workflows/build-ipa.yml)
[![Checks](https://github.com/snowDNS/BookI-installer-/actions/workflows/checks.yml/badge.svg)](https://github.com/snowDNS/BookI-installer-/actions/workflows/checks.yml)


</div>

---

> [!CAUTION]
> **Only install BookInstaller from the official source.**
>
> This project is source-available for non-commercial use under the included custom license. Anyone can inspect the code, and a malicious fork could insert a credential stealer that
> uploads your Apple ID and password to their own server, rebuild it, and redistribute it under the same
> name and icon. A malicious fork looks identical to the real app from the outside.
>
> The **only** builds I publish are:
> - **Website:** https://github.com/snowDNS/BookI-installer-/
> - **Repository:** https://github.com/snowDNS/BookI-installer-
>
> Do not install BookInstaller from any other site, AltStore source, Telegram channel, Discord server,
> app repo, or mirror, no matter how official it looks. Redistributing my builds without explicit consent is also prohibited by
> the [license](LICENSE.md).
>
---

## What it is

BookInstaller is an open-source iOS project focused on simplifying SideStore, LiveContainer and
sideloading workflows. Its source includes on-device setup, pairing, provisioning and installation
features.

**Current build:** BookInstaller 2.4.1 has a successful iOS build and test run. GitHub Actions currently provides an **unsigned IPA artifact**; it must be signed with a valid Apple provisioning profile before it can be installed on a device. The artifact is temporary and expires, so use the latest [Build IPA workflow run](https://github.com/snowDNS/BookI-installer-/actions/workflows/build-ipa.yml), not an old download link.

The whole thing is built to be simple. There's no complicated configuration, no command line, and no need
to understand how any of the underlying machinery works. You just open the app, follow a few steps, and let
it do the rest. For anyone who's ever wanted to sideload but didn't own a Mac or PC, this removes the
biggest barrier to getting started.

And because the source is available, you don't have to take my word for any of it. The full code is available for
anyone to read, audit, or contribute to, so you can see exactly what's running on your device.

## Requirements

- An iPhone or iPad on iOS 27+ (iOS 17.4+ with a pairing file
  made on a computer; from iOS 26.4, a [remote pairing one](#ios-264-to-26x-a-remote-pairing-file))
- Wi-Fi (first time only)
- Your Apple account credentials (not collected)


## How to use it

<details>
<summary>Installation status</summary>

**A successful unsigned IPA build is available from GitHub Actions.** Open the [latest Build IPA run](https://github.com/snowDNS/BookI-installer-/actions/workflows/build-ipa.yml), expand **Artifacts**, and download `BookInstaller-unsigned-2.4.1`. The ZIP contains the IPA. It is not signed and cannot be installed directly until you sign it with your own valid Apple development certificate and provisioning profile.

The former `avongg/siboot` installer and separate signed-build repository are not currently available at their documented URLs. Do not use old `curl` commands or unofficial mirrors, and do not enter your Apple Account credentials into third-party builds.

</details>

### Links

BookInstaller opens three kinds of `bookinstaller://` link, and asks before acting on any of them:

- `bookinstaller://install?url=<percent-encoded https link to an .ipa>` downloads the IPA as the
  custom .ipa and installs it, for one-tap installs from a website.
- `bookinstaller://pairingFile?data=<base64 pairing file>` imports a pairing file. SideStore sends
  one back when asked with `sidestore://pairing?urlname=bookinstaller`, which is what **Get it from
  SideStore** on the Pairing file card does.
- `bookinstaller://certificate?data=<base64 PKCS#12>&password=<password>` makes BookInstaller sign
  with that certificate from then on, once Apple lists it among your Apple ID's certificates.
  **Use SideStore's certificate** (on the “A certificate already exists” popup and the Certificates
  page) asks SideStore for its own with
  `sidestore://certificate?callback_template=bookinstaller://certificate?data=$(BASE64_CERT)&password=$(PASSWORD)`
  (percent-encoded), so a free Apple ID's one certificate serves both apps. That reply is the one
  link that doesn't ask again: SideStore has just asked whether to export it.

Discord and most chat apps only make `https://` links tappable, so to post an install link there use
`https://github.com/snowDNS/BookI-installer-/open.html?url=<percent-encoded https link to an .ipa>`. That page shows
where the IPA downloads from and hands it to `bookinstaller://install`, with a button for when iOS
doesn't open the app on its own.

### Shortcuts

BookInstaller's tools are actions in the Shortcuts app, so a shortcut, an automation, the Action
button or Siri can run them:

- **Location spoofing:** Set Location (a place picked on the map, an address, or a location from
  another action), Set Location to Coordinates, Set Location to Saved Place, Reset Location, Get
  Spoofed Location, Is Location Spoofed, Play GPX Route, Travel to Place (a route planned over
  OpenStreetMap, walked, cycled, or driven at each road's speed limit), Stop Route, Save Place and
  Delete Saved Place.
- **Sideloaded apps:** Get Sideloaded Apps (each with the day it expires and the days left),
  Refresh All Apps and Refresh App.
- **Install:** Install App (SideStore, LiveContainer + SideStore, Madeira or AltStore, stable or
  nightly), Install IPA and Install IPA from URL. These open BookInstaller, since an install can
  stop to ask something there.
- **Pairing and the rest:** Get Pairing File, Import Pairing File, Install Pairing File into Apps,
  Show Developer Mode in Settings, Is LocalDevVPN Connected, Connect LocalDevVPN and Get Activity
  Log.

The others run in the background, over LocalDevVPN like the app's own pages, so its tunnel has to
be up: connect it before them (Shortcuts' Set VPN action can), or turn on **Start LocalDevVPN when
needed**, and the action asks to continue in BookInstaller to connect it. A location set from a
shortcut stays set until Reset Location: BookInstaller keeps running in the background to hold it,
as it does when you set one in the app. Siri knows “Spoof my location to *saved place* with
BookInstaller”, “Reset my location with BookInstaller” and “Refresh my apps with BookInstaller”.
The actions' names are in English; what they say when they run is in BookInstaller's language.


## Compatibility

| iOS | Is it compatible? |
| --- | --- |
| 27+ | ✅ Yes |
| 26.4 - 26.7 | ⚠️ Yes, but [a remote pairing file is needed](#ios-264-to-26x-a-remote-pairing-file), and that requires a PC |
| 17.4 - 26.3 | ⚠️ Yes, but [a pairing file is needed](https://docs.sidestore.io/docs/advanced/alternative#pairing), and that requires a PC |
| <17.4 | ❌ No |

### iOS 26.4 to 26.x: a remote pairing file

Since iOS 26.4, the iPhone hangs up on lockdown pairing files (from jitterbugpair,
`pymobiledevice3 lockdown pair`, or idevice_pair's **Lockdown**) as soon as they connect through
LocalDevVPN, so they can't be used on the iPhone any more, however new. A remote pairing (RPPairing)
file still works:

1. On a Mac, Windows PC or Linux computer, open [idevice_pair](https://github.com/jkcoxson/idevice_pair/releases/latest)
   and plug the iPhone in. Tap **Trust** if it asks.
2. Pick the iPhone, choose **Remote pairing**, click **Create**, and keep the iPhone unlocked until
   it's done.
3. Click **Save to file…** and send the file to the iPhone by AirDrop, iCloud Drive or a cable.
4. In BookInstaller, tap **Import pairing file** (or **Replace**) and pick it.

A pairing file exported from [iLoader](https://github.com/nab138/iloader) (**Manage Pairing File** ›
**Export**) holds both kinds and works too.


## Is BookInstaller safe?

BookInstaller is built with safety and privacy in mind. The app is fully local and open source, which means
anyone can inspect exactly what it does.

**Your Apple credentials never leave your device.** They're used locally, only to sign and install your
  apps, and are never transmitted, logged, or collected in any way.

**No server, no analytics, no account.** Nothing is collected and there's nothing to sign up for.

**Fully auditable.** Every line of it can be verified in the source code.

> [!WARNING]
> All of the above is true of **this** repository and the builds published from it. It is **not** a guarantee
> that applies to forks, re-signed IPAs, or copies you find elsewhere, those can be modified to steal the
> Apple ID you type into them. If you didn't get it from
> https://github.com/snowDNS/BookI-installer-/, don't trust it with your
> credentials.

## Project layout

| Path | What's in it |
| :-- | :-- |
| `ios-app/` | The SwiftUI app — UI, install engine, certificate handling, translations |
| `ios-live-activity/` | The widget extension that draws the pairing code in the Dynamic Island and on the Lock Screen |
| `ios-tests/` | The app's unit tests (`BookInstallerTests`) |
| `rust-core/` | Rust core compiled into `BookInstallerFFI.xcframework` |
| `scripts/` | Build, check and release scripts |
| `.github/` | The current CI workflow that builds and tests the iOS app |

**Distribution status:** CI builds and uploads an unsigned IPA artifact through GitHub Actions. No signed IPA or public self-install service is currently published. The previously documented signed-build repository and siboot installer are separate projects and are not updated by this repository.


## Contributing

Issues and pull requests are welcome. If you're reporting a bug, please include your iOS version, the app
version, and the step where it failed.

Every pull request is checked by the `checks` workflow: the Rust tests and clippy, a simulator build with
the app's unit tests, and the translations (a string added to the app needs an entry in each
`ios-app/*Strings.swift`). The same checks run on a Mac with `scripts/test-rust.sh`,
`scripts/check-ios.sh` (in a clean clone, since it generates the Xcode project) and
`scripts/check_translations.py`.

## License

See [LICENSE.md](LICENSE.md). In short: you may read, modify, and share the **source**, with attribution,
for non-commercial purposes. Redistributing the official builds (IPAs) or monetizing the project in any
form requires written permission.

<div align="center">

<img src="bookinstaller-logo.jpg" alt="BookInstaller icon" width="72" />

**BookInstaller by [avongg](https://github.com/avongg)**

</div>
