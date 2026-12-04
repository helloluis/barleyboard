# Barleyboard

An experimental **native HarmonyOS English keyboard** for large touch displays. It uses InputMethodExtensionAbility/IMEKit, an offline English dictionary and a portable glide recognizer. It is a HarmonyOS **HAP**, not an Android APK.

Version **0.0.4** (built and tested off-device; physical-device validation pending). **Double-tap the dotted grip** to cycle Large → Compact → Sliver → Large. Drag the grip to move the panel. The Dock menu also offers sizes and optional docking.

When a full hardware keyboard is detected, a new editor opens only the tiny corner sliver. Double-tap to expand deliberately. Unknown/unavailable hardware detection also defaults to the sliver. Explicit expansion lasts for the current editor; opening another editor restores hardware-aware behavior.

[Download the signed v0.0.4 HAP](https://github.com/helloluis/barleyboard/releases/download/v0.0.4/barleyboard-0.0.4.hap) (development/test-device build; device installation and new behavior remain untested). SHA-256: `44ead10e2e1ce1db2d2a44d98618f2330fb0c285b8537cc40062c4a5721e3ff2`.

The dark visual approach is inspired by [FlorisBoard](https://github.com/florisboard/florisboard). This is an independent ArkUI implementation, not an official FlorisBoard release or a complete port. No FlorisBoard logos, icons, fonts, theme assets or recognizer code are bundled.

![Barleyboard Large on MateBook](docs/large-device.jpeg)

![Barleyboard Compact on MateBook](docs/compact-device.jpeg)

*Historical v0.0.3 MateBook screenshots of an authored local synthetic test page, not v0.0.4 runtime evidence. No personal typing, accounts or unrelated windows are shown. [Source-derived layout illustration](docs/layout.svg).*

## Features

- Floating panel by default; optional docking through the native IME panel API.
- Dedicated dotted grip, separate from word-swiping. Native `Panel.startMoving()` keeps movement with the system window manager.
- One brand-free header: grip, suggestions and Dock menu. Large 920×408 vp and Compact 600×300 vp; Compact is 65% as wide, with extra height retained for legibility.
- Larger key labels: 32 vp in Large, 28 vp in Compact. Suggestions: 24/22 vp. The Dock menu contains all three sizes and optional docking. Sliver is a grip-only 72×44 vp pill, initially at the lower-right visible corner.
- Glide and lift to insert the highest-ranked plausible dictionary word.
- Optional alternatives replace only the owned native preview range. When preview is unavailable, replacement is disabled rather than guessing what text to delete.
- Spaces, punctuation and backspace preserve composition ownership; cursor movement invalidates stale alternatives.
- 131,544 public English dictionary entries; no personal vocabulary bundled.
- No network permission, editor-content retrieval or typing-history storage.

## Status and limitations

**v0.0.4:** 34 synthetic panel/gesture/controller checks pass on the Mac, using the actual policy/controller sources with mocked native boundaries. The signed HAP builds and preserves its signing identity. Hardware detection, delayed native drag capture, double-tap, physical editor focus, and Bluetooth connect/disconnect are **UNTESTED on the MateBook**. No device was connected during this release.

**Historical v0.0.3** physical Huawei MateBook Fold S checks cover both size presets in native Browser and Notes: automatic entry, optional corrections, spacing, punctuation, backspace, dragging with retained editor focus, and bounded screen-edge movement. Browser docking/undocking also preserves visibility and supports typing. These are controlled synthetic UI-injection checks, not broad human-accuracy or full reboot qualification.

The original per-event movement and external-popup attempts failed on hardware. The release uses the public native movement API and an in-panel size menu. A duplicate-hide race during docking was reproduced and corrected.

Experimental development build, not a production-quality keyboard. Test results are maintained in `VERIFICATION.json`. Portable checks are not a claim of hardware compatibility. Full reboot persistence, broad human glide accuracy, tap prediction/autocorrection, Android compatibility-app input and personal-dictionary import remain unqualified. Floating geometry is retained within the active extension session, not persisted across process restart.

The controlled 20-word glide fixture currently ranks 19/20 words first. **typing → topping** remains a known failure. Three invented words pass synthetic recognizer merge/index-reconstruction tests; that does not prove a device importer or private-dictionary persistence.

Keep an existing keyboard available as a fallback. No root, privilege escalation, forced IME enabling or signing bypass is needed or provided.

## Install without USB

Opening the downloaded v0.0.4 HAP produced a user-reported “can't parse” error. Installation is **not complete**. The archive/signature checks pass; the exact file-handler failure is unconfirmed. Follow the [native HarmonyOS Terminal installation guide](docs/install-without-usb.md), using Huawei's documented debug-HAP `bm install` path. The helper verifies the artifact before requesting an in-place update. Actual MateBook execution remains untested.

## Build

Prerequisites: DevEco Studio 6.0.1 with HarmonyOS SDK/API21 and its normal Java/Node/ohpm/hvigor tools. The supplied helper defaults to the standard macOS installation; set `DEVECO_HOME` to the DevEco `Contents` directory if different.

```sh
python3 build.py
node test_panel.cjs
node test_geometry.cjs
node test_writer.cjs
node test_core.cjs
```

`build.py` copies `build-profile.template.json5` to the ignored `app/build-profile.json5` if absent and builds the unsigned HAP. The public corpus is included, so downloading a separate dictionary or personal messages is unnecessary. The dictionary checksum/provenance is in `dictionary-provenance.json` and packaged source notices.

For hardware deployment, open `app` in DevEco Studio and configure **your own** legitimate Huawei developer signing/profile for your device. Signing credentials and standalone provisioning profiles are not distributed in this repository. A separately hosted signed development HAP is device-bound to the author’s configured test device; it is not a generally installable production release. Trust, account agreements and system keyboard selection remain user decisions. Do not commit the generated signing configuration.

The bundle remains `dev.foldae.englishkeyboard` for signing/update continuity; Barleyboard is the public/app display name. The keyboard itself intentionally has no brand heading.

Then build the signed HAP normally, install using DevEco or `hdc -t <your-device> install -r <your-signed.hap>`, open Barleyboard and use **Open system keyboard chooser**. Select the native keyboard through the normal system UI. Do not uninstall the fallback or use force-enable commands.

## Source/build correspondence

Each build embeds `resources/rawfile/source-manifest.json`: SHA-256 hashes of selected application source and public resources, excluding the manifest itself and all signing configuration. `VERIFICATION.json` records the current off-device checks and signed artifact digest; `docs/verification-v0.0.3.json` preserves historical device results. The report also records the manifest digest. Match the manifest to the files in the tagged source commit. The source tree excludes signing credentials, device identifiers and proprietary SDK binaries. The separately hosted signed HAP necessarily embeds its device-bound development profile; it contains no private signing key. This is source correspondence evidence, not a claim of bit-for-bit reproducible Huawei signatures.

## Privacy and contributions

Use invented test words only. Never submit conversations, personal dictionaries, credentials, device profiles, private logs or screenshots of unrelated content. Changes to composition/selection safety should include synthetic regression tests. Keep input diagnostics content-free and remove temporary diagnostics before distribution.

## License and provenance

[Apache-2.0](LICENSE), with attribution in [NOTICE](NOTICE) and packaged notices.

- Gesture geometry adapted from [AnySoftKeyboard](https://github.com/AnySoftKeyboard/AnySoftKeyboard), commit `45c8737c5041af7f666a765a1254af0a999e6c1e`, Apache-2.0. Android/Rx dependencies removed; portable coordinate/template matching, deterministic dictionary merging and safe native composition added.
- English frequency corpus: AOSP LatinIME `en_wordlist.combined.gz`, byte-identical source SHA-256 `07682388185c285d307e341d1733331af8699f735b4137e9f22571017fab69d2`. ASCII alphabetic entries of at most 32 letters, lowercased and case variants merged by maximum frequency. Original AOSP notice retained. No other corpus or private seed included.
- FlorisBoard provides visual inspiration only. Its repository code is Apache-2.0; external assets/themes have separate licensing considerations and are not bundled here.
- Native UI/panel integration and original design study: Barleyboard contributors, Apache-2.0.
