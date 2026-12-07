# Barleyboard

An experimental **native HarmonyOS English keyboard** for large touch displays. It uses InputMethodExtensionAbility/IMEKit, an offline English dictionary and a portable glide recognizer. It is a HarmonyOS **HAP**, not an Android APK.

Current installed build: **0.0.30**, native API21, updated in place with signing/data continuity verified. Compact, Sliver and docked mode survived physical keyboard-process restarts; Luis confirmed Bluetooth-reconnected repeated Beaniebot field taps remain hidden while hardware typing works. **Double-tap the dotted grip** to cycle Large → Compact → Sliver → Large; drag it to move the panel. The keyboard icon opens the size, key-click mute, Close and dock/float controls. Action controls use original outline icons, accessibility labels and native hover tips. Character keys and word suggestions remain text. See [visual design and device previews](docs/visual-design.md).

Bluetooth suppression is **verified for the tested MateBook/keyboard combination**. The framework-owned popup fix is retained. Physical testing rejected0.0.28's blanket UNKNOWN suppression: all13 built-in input devices reported UNKNOWN. v0.0.29's any-alphabetic-key fallback also misidentified one internal shortcut device. v0.0.30 checks five distributed alphabetic capabilities and a keyboard source for UNKNOWN devices; failed/incomplete queries stay unknown. This reads static capabilities, never key events or text. Actual Bluetooth-disconnected reopening now passes. Luis explicitly confirmed reconnect/repeated Beaniebot field taps stay hidden while hardware typing works on0.0.30. This user-confirmed physical result is separate from automated source tests. Huawei clamshell handover and the WPS read-only PDF popup remain open. [Acceptance checklist](docs/hardware-keyboard.md).

Size and dock/float choices persist in private app preferences, loaded before UI attachment. Compact1170×585, Sliver140×85 and docked Compact3240×585 survived separate keyboard-process restarts on the MateBook. First-visible window samples matched saved dimensions; this is not a frame-by-frame proof of zero flash. Consecutive glide spacing passed after restart. Starting Large floating was restored and also persisted. Each forced process-stop test required a second fresh editor-focus cycle; same-field tap after Close also stayed hidden until focus changed away and back. Seamless recovery is not claimed. No device reboot, data reset or dictionary access. Position tracking is unchanged; cross-process coordinate persistence is outside this change.

The dark visual approach is inspired by [FlorisBoard](https://github.com/florisboard/florisboard). This is an independent ArkUI implementation, not an official FlorisBoard release or a complete port. No FlorisBoard logos, icons, fonts, theme assets or recognizer code are bundled.

![Barleyboard Large on MateBook](docs/key-surfaces-large-v026.png)

## Key feel and local sound (0.0.26)

The normal-shaped mode key shows its destination (`123` or `ABC`) in bundled Source Serif 4, with a muted slate tint. Vertical gaps between character-key faces are 10 logical units rather than 22, with unchanged labels/recognition centers and larger visible caps. Backspace uses a centered original vector icon. Character keys have restrained raised shading and an immediate recessed press state; their hitboxes stay fixed. Action keys use the same visual treatment. Press state clears on release, cancellation, multi-touch, editor change and resizing. The full glide path remains separate from its fading visual trail.

A 142 ms [tactile mechanical-key recording by StavSounds](https://freesound.org/people/StavSounds/sounds/766628/) is bundled under verified **CC0**, with quiet 0.22 playback gain. [Listen to the bundled sample](app/entry/src/main/resources/rawfile/key-click.mp3). No network or microphone is used. The speaker icon in the keyboard menu toggles a private, persistent mute preference. Its v0.0.25 stale-icon defect is fixed; both directions and persistence across an extension-process restart passed on the MateBook in v0.0.26. Playback follows system media volume/mute and silent/vibrate mode, and plays at most once per tap or accepted glide, never on each crossed key.

**Physical audio gate:** Huawei's Basic input-method mode blocks speaker/multimedia APIs. v0.0.22 encountered that restriction on the MateBook. v0.0.26 checks the supported security-mode API and leaves audio inactive in Basic mode; it does not change the mode or bypass it. Full mode must be selected by the user in system keyboard settings. Audible device playback is **not verified while that decision is pending**. Visual/typing tests are separate. Font license and per-file audio provenance: [asset notices](LICENSES/ASSET-NOTICES.txt).

*The v0.0.26 previews are actual keyboard-only MateBook captures from synthetic test content. They do not prove audio, broader usability, or closure of the known functional failures. Detailed results are in [VERIFICATION.json](VERIFICATION.json).*

## Terminal symbols and floating position (0.0.21)

The symbol layer has two full-size pages; **⇄** switches pages. The first page exposes `~`, backtick, `[ ] { }`, `|`, backslash and terminal operators. All ASCII digits/punctuation are available. Symbol taps insert literal characters without smart spacing/case changes. **⇥** is Tab, not whitespace: it uses the native input-event API only after the system grants authorization. The prompt does not queue a delayed key; refocus the target editor and tap Tab again. Permission refusal leaves ordinary symbol entry available. Actual Tab completion passed in the installed native HiShell 7.0.0.40 after user-approved authorization: `ech` → `echo`, then an explicitly spaced synthetic command printed its marker. Browser key-down and focus traversal passed without text insertion, but key-up was not observed in three scoped tests. HiShell same-editor reopening after manual Close is also unreliable; both limitations remain open.

Compact snap-back was reproduced on v0.0.20: dragging changed the real native window position but a later show reapplied stale cached coordinates. The candidate observes its own window rectangle and retains a separate position for each size; viewport changes clamp only as needed. The physical Compact Close/refocus reproduction now passes in Browser and Notes. Large drag/typing/reopen and Compact size round-trip pass. Sliver retains its dragged corner and restores Large after transition settling; the initial immediate-cycle assertion failed and remains in the verification record. Position retention is within the running extension; process/reboot persistence remains unverified.

![Terminal symbol page, actual MateBook synthetic fixture](docs/terminal-compact-v021.png)

## Features

- Floating panel by default; optional docking through the native IME panel API.
- Dedicated dotted grip, separate from word-swiping. Native `Panel.startMoving()` keeps movement with the system window manager.
- One brand-free header: grip, suggestions and keyboard-controls icon. Large 920×408 vp and Compact 600×300 vp; Compact is 65% as wide, with extra height retained for legibility.
- Larger key labels: 32 vp in Large, 28 vp in Compact. Suggestions: 24/22 vp. The icon menu contains all three sizes, Close and optional docking. Sliver is a grip-only 72×44 vp pill, initially at the lower-right visible corner.
- Glide and lift to insert the highest-ranked plausible dictionary word. The separate 26%-opacity visual trail is wide and rounded, fading over 280 ms without dropping recognizer samples.
- Optional alternatives replace only the owned native preview range. When preview is unavailable, replacement is disabled rather than guessing what text to delete.
- Spaces, punctuation and backspace preserve composition ownership; cursor movement invalidates stale alternatives.
- 131,544 public English dictionary entries; no personal vocabulary bundled.
- No network permission or typing-history storage. Plain-field spacing classifies at most one transient character on either side of the cursor, without storing/logging it. No surrounding-text reads in password/special-field tap input.

## Status and limitations

**Current:** terminal symbols, native Tab dispatch and floating-position retention are added; Native Tab completion is physically verified after user approval; Browser key-up and HiShell manual-Close/reopen remain limited. Icon-only actions and a short translucent glide trail are implemented. The current signed source/artifact identity and physical versus mocked results are recorded in `VERIFICATION.json`. Earlier v0.0.15 Browser/Notes checks passed glide spacing, Close/reopening and the three-size layout. Docking failed on hardware; the v0.0.17 attempt did not finish fixing it. The v0.0.19 acknowledgement experiment also failed on hardware. Both unsuccessful docking changes were removed from v0.0.20; their evidence remains in the private development workspace. Dock/float visibility remains unresolved, alongside WPS. Current visual/typing results are independent of those failures.

**Physical findings retained:** Bluetooth connect hides the complete keyboard and disconnect/refocus restores it. WPS Office 12.1.3.28090 reproduced the read-only PDF popup. Clamshell/native-keyboard handover, restart persistence and private import remain unfinished. The initial v0.0.6 mocked activation pass did not establish WPS correctness.

**Historical v0.0.3** physical Huawei MateBook Fold S checks cover both size presets in native Browser and Notes: automatic entry, optional corrections, spacing, punctuation, backspace, dragging with retained editor focus, and bounded screen-edge movement. Browser docking/undocking also preserves visibility and supports typing. These are controlled synthetic UI-injection checks, not broad human-accuracy or full reboot qualification.

The original per-event movement and external-popup attempts failed on hardware. The release uses the public native movement API and an in-panel size menu. A later docking lifecycle regression is tracked separately; historical docking success does not close it.

Experimental development build, not a production-quality keyboard. Test results are maintained in `VERIFICATION.json`. Portable checks are not a claim of hardware compatibility. Full reboot persistence, broad human glide accuracy, tap prediction/autocorrection, Android compatibility-app input and personal-dictionary import remain unqualified. Floating geometry is retained within the active extension session, not persisted across process restart.

The controlled 20-word glide fixture currently ranks 19/20 words first. **typing → topping** remains a known failure. Three invented words pass synthetic recognizer merge/index-reconstruction tests; that does not prove a device importer or private-dictionary persistence.

Keep an existing keyboard available as a fallback. No root, privilege escalation, forced IME enabling or signing bypass is needed or provided.

## Install without USB

Opening the downloaded v0.0.4 HAP produced a user-reported “can't parse” error. Cable-free installation remains unresolved. The target device did not expose the Terminal or App Center assumed by the earlier [investigated route](docs/install-without-usb.md). Do not treat that guide as a verified installation path. Current development builds are installed in place through authorized HDC/DevEco access with the existing signer; no uninstall or data reset is required.

## Build

Prerequisites: DevEco Studio 6.0.1 with HarmonyOS SDK/API21 and its normal Java/Node/ohpm/hvigor tools. The supplied helper defaults to the standard macOS installation; set `DEVECO_HOME` to the DevEco `Contents` directory if different.

```sh
python3 build.py
node test_panel.cjs
node test_geometry.cjs
node test_writer.cjs
node test_core.cjs
node test_activation.cjs
node test_session.cjs
node test_trail.cjs
node test_symbols.cjs
python3 test_tab.py
node test_key_feedback.cjs
node test_sound.cjs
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
