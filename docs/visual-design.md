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
