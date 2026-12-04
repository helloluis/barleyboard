# Action icons and glide feedback

Design revision, 4 December 2026. Native ArkUI/API21; no API26 dependency.

The floating keyboard is brand-free. Action controls use original outline icons with a consistent rounded stroke. Character keys, punctuation and word suggestions remain text. The keyboard icon opens Large, Compact, Sliver, Close and Dock/Float. A sage border/background marks the selected size or mode; action labels remain available to accessibility services and supported native hover tips. Targets are 52×56 vp in Large and 52×48 vp in Compact. The dotted grip stays separate from typing, supports dragging and double-tap size cycling. Sliver stays a grip-only 72×44 vp pill.

Large remains 1794×795 physical pixels and Compact 1170×585 at the measured MateBook density. No automatic sliver is used when a hardware keyboard is present: the policy hides the whole keyboard. Character labels remain 32/28 vp and suggestions 24/22 vp.

## Glide trail

The visualization uses a separate transparent canvas: maximum combined opacity 26%, rounded 20 vp strokes in Large and 18 vp in Compact, with a 280 ms quadratic fade. Old segments expire by age; a 33 ms visual timer also fades a stationary tail. Layer opacity limits overlapping strokes, avoiding a bright knot. Lift, cancel, resize and editor transitions clear it. The visual queue is bounded separately; the recognizer retains the complete gesture and uses the unchanged dictionary/ranking path. Moving the finger need not repaint every key.

## Physical preview

These are cropped keyboard-only captures from a synthetic test on the MateBook, v0.0.20. They contain no personal vocabulary, documents, account content or unrelated windows.

![Large icon menu](icons-menu-large-v020.png)

![Compact keyboard](icons-menu-compact-v020.png)

![Short fading tail during a controlled swipe](glide-trail-v020.png)

![Tail cleared after lifting](glide-lift-v020.png)

The captures demonstrate appearance, not measured animation frame rate. The 280 ms expiry and retention of recognition samples have separate deterministic source tests. Final runtime status and later artifact identities belong in the verification report; screenshots are not evidence for a later untested build.

## Acceptance and remaining issues

Test all three sizes for clipping/bounds, touch input, focus retention and drag/double-tap behavior. Test menu actions, docking, Close/reopen, consecutive glides, punctuation, backspace and alternatives in Browser and Notes. Hover tips and accessibility labels are separate from icon appearance; a screen-reader session has not been qualified.

The actual WPS read-only PDF popup and dock/float visibility are open failures. Earlier mocked lifecycle tests did not close it. Huawei clamshell handover, full restart persistence and private-dictionary import also remain open. The Bluetooth connect/hide and disconnect/refocus transitions were physically confirmed before this visual revision; preserve those regressions.

All new SVG icons are original project artwork under the repository's Apache-2.0 license. FlorisBoard is visual inspiration, not a bundled asset or gesture dependency.

## Terminal keys and stable corner placement — 0.0.21

Keep the existing 26 character-key hit targets. Two literal ASCII symbol pages use the same canvas grid; ⇄ replaces Shift only in symbols, and ⇥ replaces the comma footer only in symbols. Alphabet Shift, letter layout and glide path data are unchanged. Tab is a real native key down/up pair behind the platform's own authorization, with no spaces/text fallback.

Track the actual native window rectangle because startMoving takes ownership of the drag and may not deliver a final touch update. Preserve each size's last position across typing, symbol pages and hide/show; clamp to screen bounds without resetting to a default. WPS read-only activation and dock/float visibility remain open.


## Raised keys and quiet click — 0.0.24

- Mode key: ordinary rounded rectangle; destination label `123` / `ABC`, Source Serif 4 (SIL OFL 1.1), muted slate `#414653`. Zero internal text padding prevents the SDK default from clipping the label.
- Canvas key surfaces: shallow dark lower edge, restrained light upper edge, charcoal face. Pressing removes the raised edge and darkens/recesses the face without translating the component or changing its hitbox. Cancel, multi-touch, editor generation, drag, size changes and release clear pressed states.
- ArkUI buttons: matching normal/pressed shadows and border highlights. Explicit radius follows the border declaration because setting the border otherwise reset the visible radius on the physical PC.
- Keep all three manual panel sizes, literal terminal symbols, automatic glide entry, 280 ms trail and per-size positions. Sliver remains a grip-only pill and does not emit key clicks while dragging/cycling.
- Local preloaded SoundPool (two streams), 142 ms CC0 mechanical-key sample, 0.22 gain. A speaker/mute icon joins the existing menu. No recurring sound on glide movement and no recording/network permission. A 35 ms duplicate guard prevents rapid duplicate callbacks; system mute/volume/silent mode remain authoritative.
- Basic-mode audio is deliberately inactive: Huawei documents speakers/multimedia as restricted. Full mode is a user-controlled system gate, not something the app enables. Mute preference is private; no words, key identities or typing counters are logged.

![Large, actual MateBook](key-surfaces-large-v024.png)
![Compact, actual MateBook](key-surfaces-compact-v024.png)
![Compact key held, actual MateBook](key-pressed-compact-v024.png)
![Sliver, actual MateBook](key-sliver-v024.png)

Earlier v0.0.22 had a clipped mode label and attempted audio initialization before checking Basic mode. Both defects were found on the device; the corrected release retains those failed observations in its development evidence. Sound policy and press cancellation have source-level tests; actual audible output remains a separate acceptance gate.


## Tighter rows, centered Backspace and reactive controls — 0.0.26

Character faces grow from 108 to 120 logical vertical units in the existing 390-unit canvas. The row pitch stays 130, reducing visible gaps from 22 to 10 without shrinking labels, changing recognition centers, resizing the panel or reducing touch targets. Labels are centered in the taller faces. Shift and Backspace semantic targets grow to match. Backspace is original, vertically symmetric SVG artwork centered by the native button layout, avoiding font ascent/baseline differences. Sliver has no character rows and retains its existing grip-only geometry.

The mute callback changed audio state on v0.0.25 but its icon did not redraw. The shared action builder passed state by value. It now takes one typed object literal by reference, as required by [Huawei's builder parameter rules](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-builder/). This also keeps other action icons, selected states and accessible labels reactive. The audio permission gate remains separate.

![Large, v0.0.26 physical synthetic fixture](key-surfaces-large-v026.png)
![Compact, v0.0.26 physical synthetic fixture](key-surfaces-compact-v026.png)
![Sliver, v0.0.26 physical synthetic fixture](key-sliver-v026.png)
