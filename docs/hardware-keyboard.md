# Hardware keyboard and sliver policy (v0.0.4)

This release uses the documented native `@kit.InputKit` / `inputDevice` asynchronous `getDeviceList()` and `getKeyboardType()` calls, plus `on/off("change")`. Only `ALPHABETIC_KEYBOARD` counts as a full keyboard. No Bluetooth scanning, names/addresses, key monitoring, extra permissions or diagnostic typing logs are used.

Huawei explicitly documents physical-keyboard detection as an input-method use case:
- [Input device guide](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/inputdevice-guidelines/)
- [InputDevice API](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inputdevice/)

SDK API21 declarations and a real DevEco build confirm the interfaces are available at compile time. This does **not** prove what the MateBook reports for its Bluetooth keyboard. Physical hotplug classification is pending.

Enumeration precedes panel showing; failure/500ms timeout defaults to a sliver, preventing full-size flashing while awaiting detection. Stale query results are discarded. A physical-keyboard arrival collapses the panel; a disconnect restores the last explicitly selected size. Same-state events do not override manual expansion. New editors reset that expansion while hardware is present. Preferences currently last only for the extension session.

The dedicated grip classifies a second short tap within 350ms/24vp as one size cycle. Motion >=8vp starts native `Panel.startMoving()` while the pointer is down. Movement, cancellations, multi-touch and long presses cancel double-tap recognition. Native movement is deliberately deferred until movement starts so it cannot swallow the second tap. This revised gesture/native-window interaction needs physical validation; mocked tests do not establish it.

## Hardware acceptance on reconnect

Keep the built-in keyboard available. Use blank synthetic Browser and Notes fields:
1. Connect the Bluetooth keyboard; focus each editor. Only the sliver should open; physical typing should retain focus.
2. Double-tap: Sliver → Large → Compact → Sliver; one cycle per double-tap. Single tap must not type or expand. Full sizes remain 1794×795 / 1170×585 pixels at the verified 1.95 density; sliver is ~140×85 pixels.
3. Drag each mode, including screen edges. No word insertion, unintended cycle or focus loss.
4. Glide `hello world`; verify automatic entry, alternatives, spaces, punctuation and backspace. Resize/reopen and repeat in the other editor.
5. Connect/disconnect the physical keyboard while visible. Check dock → hardware arrival → floating sliver; explicit expansion stays until another editor starts.
6. Verify lock/unlock and extension restart separately. No restart success is claimed here.

If the system rejects the tiny panel dimensions, misclassifies hardware, or cannot start native movement from a Move event, preserve evidence and reassess; do not force system permissions or silently shrink full sizes. Existing v0.0.3 artifact remains available locally for controlled recovery, subject to normal OS version/signing rules. Do not uninstall app data to downgrade.
