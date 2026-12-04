# Install v0.0.4 on HarmonyOS PC without USB

## Current result and limits

The v0.0.4 file is a native signed **HAP**, not an Android APK. A user reported “can't parse” when opening the browser download. That is a **failed installation attempt**, not a completed release. No exact native installer error code or screenshot has been captured, so the responsible file handler and failure cause are still unconfirmed.

On 4 December 2026, the public HTTPS download matched the built artifact. Huawei's SDK verified the signature; ZIP CRC and module metadata checks passed. It contains ArkTS/native HarmonyOS module metadata, supports `2in1`, and has no Android manifest. The bundle is `dev.foldae.englishkeyboard`, versionCode 4/versionName 0.0.4. Its signer and authorized device set match the last installed v0.0.3. No replacement package or signing change is justified by the available evidence.

The existing Huawei-issued **debug** profile is currently valid and expires **17 December 2026 at 21:36 GMT+8**. This establishes existing debug-signing eligibility, not eligibility for public store or designated-device release distribution. No new enrollment, agreement, public submission or certificate was requested.

## Recommended supported route: native Terminal

Huawei's [HarmonyOS PC Terminal command reference](https://consumer.huawei.com/cn/support/content/zh-cn16083991/) explicitly lists `bm install`, requires Developer Mode and limits these commands to debug applications. The package meets that documented profile type. Its [Terminal guide](https://consumer.huawei.com/cn/support/content/zh-cn16052280/) explains opening Terminal from App Center. **This is the native HarmonyOS Terminal, not TAWC/Linux or an Android terminal.**

1. Keep the existing keyboard installed and Developer Mode enabled. Open **App Center → Terminal** on the MateBook.
2. Paste the following. It downloads the inspectable helper to a fresh temporary file, then executes it. The helper downloads only the signed HAP, verifies the pinned SHA-256, and runs `bm install -r -p` once. No USB, Mac connection or new account is needed by this documented workflow.

```sh
barley_setup=$(mktemp) &&
curl -fL 'https://github.com/helloluis/barleyboard/releases/download/v0.0.4/install-barleyboard-0.0.4.sh' -o "$barley_setup" &&
sh "$barley_setup"
```

3. Normal system authentication/consent, if presented, is your decision. The helper never invokes sudo, changes permissions/policies, switches users, force-enables a keyboard, uninstalls or resets data. If it fails, keep the existing keyboard and report the exact terminal error once. No automatic retries or privilege escalation are implemented.
4. Successful Bundle Manager output should include `install bundle successfully.` Open Barleyboard and confirm **0.0.4**, then test both Browser and Notes. Actual update, data preservation and new keyboard behavior remain **UNVERIFIED until tested on the MateBook**. No reboot is requested.

For a HAP already downloaded to a known native-accessible path, the underlying command is:

```sh
bm install -r -p '/actual/path/to/barleyboard-0.0.4.hap'
```

Replace the path with the actual file path; do not paste the placeholder literally. The helper avoids guessing the native Downloads path. It preserves its own staging directory on failure for inspection. The `-r` option requests an in-place update under the active user. No downgrade or automatic permission-grant flags are used.

[Direct HAP](https://github.com/helloluis/barleyboard/releases/download/v0.0.4/barleyboard-0.0.4.hap), 1,907,102 bytes:

```text
44ead10e2e1ce1db2d2a44d98618f2330fb0c285b8537cc40062c4a5721e3ff2
```

## Other routes reviewed

- **Designated-device distribution:** Huawei supports browser/share-link distribution to PC/2in1 without a public AppGallery submission, but requires a **release certificate and designated-device release profile**, application registration and appropriate account access. [Overview](https://developer.huawei.com/consumer/cn/doc/app/agc-help-internal-test-overview-0000002253054942/) · [Profile prerequisites](https://developer.huawei.com/consumer/cn/doc/app/agc-help-internaltest-profile-0000002283260129/). Current local evidence only establishes debug signing; this alternative's account eligibility and in-place identity compatibility are not verified. Do not fabricate a release profile or re-sign with another identity. Any required signing-identity change, enrollment or agreement needs the owner's decision.
- **Enterprise double-click/offline installer:** Huawei's [official enterprise guidance](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-Guides/permissions-for-enterprise-apps/) restricts this route to qualifying Qingyun Pro/Enterprise devices and enterprise profiles. Do not assume a consumer MateBook qualifies, or alter system parameters to enable it.
- **Public AppGallery submission:** not authorized by this installation task; not needed for the recommended debug-Terminal test.
- **`.app` archive:** is native multi-module/store packaging, not an APK. Repacking this single entry HAP as `.app` does not grant installation rights or fix the unexplained open-file error. It is not substituted here.

## Verification scope

`test_distribution.py --hap <verified-local-v0.0.4.hap>` checks success, failed download, corrupted bytes, native denial, error text with a zero exit status, and ambiguous output. It uses fake command boundaries on the Mac and never installs anything. These tests are installer-control-flow evidence, not native Terminal execution. The actual HAP is unchanged from source tag v0.0.4; distribution documentation/helper commits are separate.

Private dictionaries, conversations, signing private keys and standalone provisioning profiles are excluded. The existing private importer and device provisioning remain paused.
