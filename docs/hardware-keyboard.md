## 0.0.30 physical follow-up

The 0.0.28 UNKNOWN policy failed on the physical MateBook after disconnect: all13 internal devices reported UNKNOWN. Checking any alphabetic capability (0.0.29) also failed: an internal shortcut device supports part of the sample. The supported0.0.30 fallback checks A/E/M/Q/Z capabilities (the API maximum is five codes) and requires a keyboard source. Known ALPHABETIC types still suppress directly; incomplete/failed/timeout queries stay unknown. Aggregate profile changes contain only counts, never IDs/names/key events/text. Source regressions cover absent, partial-alpha internal, full-alpha keyboard, non-keyboard source and failed/incomplete capability responses. A different physical keyboard still requires qualification.

On hardware0.0.30: Bluetooth absent→normal focused Browser reopening passes. Compact, Sliver and Compact-docked survive separate process restarts and restore their first sampled visible geometry. Post-restart glide spacing passes. Starting Large-floating restored and restart-verified. Every forced stop required a second fresh focus cycle; this limitation is retained. Luis subsequently confirmed Bluetooth reconnect/repeated Beaniebot field taps stay hidden with hardware typing working on0.0.30. No reboot/import/other-keyboard change.

## 0.0.28 persistent layout and framework-owned visibility

The size and docking preference is a single private `keyboard-panel` / `layout-v1` value, validated before use. It contains no text or identifiers. Restore precedes resize, UI-content attachment and application show. Save/flush only from explicit menu/cycle actions, serialized with panel changes. System hiding, Bluetooth churn and temporary Sliver floating never replace the user preference. Window coordinates remain per-size in-memory tracking; cross-process coordinate persistence is outside this change.

`test_preferences.cjs` exercises real store/controller code using synthetic storage/native boundaries. It is not physical restart proof. The prepared0.0.27 Bluetooth changes are included in0.0.28: native panel show/hide events are authoritative, and a framework reveal is hidden while hardware state disallows it. Real Beaniebot field taps and connect/disconnect remain mandatory physical checks; do not equate a mock or window sample with actual hardware typing.

# Yielding, Close, editor activation and three sizes

## 2026-12-07: Bluetooth field-focus regression — candidate0.0.27

Reported: tapping Beaniebot web fields repeatedly opens a virtual keyboard despite an active Bluetooth keyboard. Keyboard identity (Barleyboard versus Huawei) is still awaiting Luis's answer; do not blame the web app or declare this the physical root cause. Device access paused; no HDC/installation/testing was performed for this change.

**Reproduced source defect:** v0.0.26 only set `shown` when its own `panel.show()` resolved. A framework-owned reveal therefore left `shown=false`; hardware suppression returned early from `hidePanel()` even though the real panel was visible. An actual-source test supplying the independent native show event fails on the old code. The old tests modeled only application-owned visibility and missed this.

Candidate observes documented `Panel.on('show'/'hide')` events (available sinceAPI10 in installedAPI21 declarations). It dismisses only its own panel when the physical-keyboard/other-IME/Close policy blocks display, without detaching the client or changing another keyboard. Native visibility revisions prevent stale promises from overwriting newer native state. Hardware topology changes invalidate cached absence immediately; failed, timed-out or UNKNOWN classification never authorizes showing. A late asynchronous show rechecks policy. No Bluetooth scanning, key interception, field contents or device identifiers are logged.

**Mac results:**15 targeted actual-source simulated-framework cases,46 panel/policy cases,20 activation cases,13 session cases and23 composition cases pass; unsigned native HAP0.0.27 builds onAPI21. The ordinary-input/contenteditable cases simulate their IME attachment sequences; they do not execute a browser DOM or prove Huawei event delivery. No claim of zero transient frames or physical hardware typing success. The installed0.0.26 evidence remains historical; no signer/profile change or install.

**Next physical acceptance:** identify the actual shown keyboard and active IME first. With Bluetooth already connected, start/reopen the extension and tap each synthetic input/textarea/contenteditable repeatedly (12+ each), including navigation/refocus and same-field taps. Barleyboard must stay fully hidden, including no persistent sliver; record any transient flash. Type on the physical keyboard and verify caret/editing remain functional. Connect while Barleyboard is showing, repeat taps, then disconnect and verify the next legitimate editable focus restores normal use. Repeat in Beaniebot with nonprivate draft text, Huawei Browser and Notes; preserve fallback. Include rapid connect/disconnect, initial enumeration, unavailable classification, close/reopen, and unrelated mouse events. If Huawei's own keyboard is responsible, this Barleyboard patch cannot control it; inspect its supported settings/events separately, without disabling focus or another keyboard.

Sources: [Huawei Panel API](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inputmethodengine/), [input device classification/events](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inputdevice/); local API21 inputMethodEngine.d.ts1910–1949 and inputDevice KeyboardType9+.

## Fifth closeout issue: read-only PDF scrolling

The actual reader is **WPS Office 12.1.3.28090**. The read-only popup was reproduced on the MateBook with a synthetic PDF and remains open. A regression using the actual v0.0.5 extension source reproduced an orphan keyboardShow being inherited by a later inputStart without its own show request. This is a demonstrated code defect, **not proof of the event sequence in Luis's PDF reader**.

v0.0.6 clears visibility permission on every attachment. Only a keyboardShow for the current attachment can permit display. For ordinary panel.show requests (including hardware transitions), a bounded metadata-only cursor query verifies that the current client is still responding; stale asynchronous results, errors, negative indices and a 500 ms timeout cannot authorize display. InputStop/hide/destroy revoke permission. Docking validation/acknowledgement experiments failed on hardware and were removed from v0.0.20. Dock/float may leave the panel hidden and remains an open regression. The ordinary popup guard is retained; do not report the mode-transition experiments as a fix. App focus, display changes and hardware enumeration cannot manufacture it. No PDF contents, surrounding text, placeholder, app name or document path are read by this activation check.

The SDK has no universal readOnly/isEditable flag on EditorAttribute. A healthy attached client plus a framework show request is the available contract, not independent proof that every app uses it correctly. If the reader keeps a healthy hidden editor and explicitly requests the keyboard while scrolling, this guard alone cannot distinguish that from a genuine editable field. Inspect the real reader's content-free lifecycle sequence after reconnection; do not block all PDFs, PATTERN_NULL, search, numeric fields or annotations to hide the symptom.

New Mac evidence: 16 extension/controller lifecycle tests pass, including simulated search, annotation and fillable numeric-form clients. The earlier 76 composition/session/panel/bounds checks pass again. v0.0.5 and its 76-check report remain historical; this is a separate v0.0.6 artifact.

Physical PDF acceptance, using a synthetic document in the **actual reader**:

- Record reader name/version and the active keyboard. No guessed reader identity.
- Scroll/zoom/select/copy read-only text with no focused editor: no Barleyboard panel. Repeat after closing search and after leaving an annotation/form field, and after returning from Browser/Notes.
- Search text, annotation text and fillable forms must still open and accept input when the reader supports them. Close those editors and return to scrolling: panel disappears without resurrection.
- Repeat with Bluetooth connected, then disconnected, and in clamshell mode. Preserve the fallback keyboard. Inspect event names, session generations, probe success/failure and request timing only; no document/text contents in logs or screenshots.
- A malformed/stale-client result must hide conservatively; verify recovery through a fresh legitimate editing session. Do not claim the PDF issue closed until these real-reader tests pass.

Reference: [Huawei attachment options](https://developer.huawei.com/consumer/en/doc/harmonyos-references/capi-inputmethod-attach-options-capi-h/) distinguishes attaching an input connection from requesting visible keyboard UI. Our implementation uses the installed API21 IMEKit attachment/show lifecycle and InputClient cursor API, not an invented ArkTS showKeyboard property.

The December 4 requirement supersedes v0.0.4's automatic sliver policy: **hide completely while another keyboard is present**. Large, Compact and Sliver remain manual choices. No other keyboard is disabled, switched or modified.

Hardware detection uses native inputDevice.getDeviceList(), getKeyboardType() and on/off('change'). An alphabetic keyboard blocks panel showing, including after an explicit size selection. Unknown/failed detection also hides conservatively; refresh is bounded at 500 ms. No Bluetooth scan permission, device names, key monitoring or private text logging. Physical connect/hide and disconnect/refocus were confirmed on v0.0.12. Physical keyboard typing and clamshell transitions remain separate checks.

Native IME handover uses inputMethod.getSetting().on('imeChange') and current-method inspection. The extension explicitly hides on inputStop; keyboardHide handles system visibility requests. The prior physical docking self-hide fix is preserved but narrowed to actual flag transitions; hardware/other-IME policy and inputStop still prevent re-show. **No public API reviewed here proves visibility of Huawei's special clamshell keyboard while Barleyboard remains the selected IME.** If Huawei does not deliver normal handover events, that path remains unresolved. Do not infer another keyboard's visibility from fold angle alone.

Close is inside the Dock menu. It hides only our panel, finalizes current composition without deleting text, and latches dismissal for the current input session. Duplicate show/start/display events do not release the latch. A genuine inputStop followed by a fresh editor session permits reopening when no other keyboard is present. The app's normal system keyboard chooser remains available. These routes pass mocked lifecycle checks; actual focus retention/reopen is a mandatory hardware gate.

Glide spacing classifies at most one character on either side of the cursor, transiently, only in ordinary TEXT/PATTERN_NULL fields. It stores/logs neither character. Repeated identical editor attributes no longer discard composition. Each new word finalizes the previous preview; optional alternatives only address the owned preview. Password/special-field taps never retrieve surrounding text. No personal dictionary is included.

## Required physical closeout, Browser AND native Notes

Use blank synthetic documents, keeping the built-in keyboard available:

1. Verify installed version first; consult the current verification report rather than assuming a historical version. Install the signed candidate in place with the same bundle/signer and no data removal.
2. Glide 20 consecutive words; confirm one separator per boundary. Include punctuation, explicit space, newline, correction, backspace, caret movement and rapid metadata/focus changes. Confirm no lost/replaced words or duplicated commits.
3. While visible, connect Bluetooth: the entire panel must disappear, not become a sliver. Physical typing must retain focus. Repeat disconnect/reconnect, editor switches and unrelated device removal. Record classification/events only, never actual typed text.
4. Fold into clamshell and display Huawei's keyboard: Barleyboard must disappear. Test returning, changing editors and native keyboard selection. If documented signals are absent, record that concrete gap and reassess; no screen scraping or permission bypass.
5. Dock → Close: preserve text/caret, no immediate resurrection from duplicate events. Leave the editor, return and reopen normally. Repeat floating and both full sizes; test system chooser recovery. No input injection into unrelated documents.
6. With other keyboards absent, double-tap Large → Compact → Sliver → Large; drag all sizes, screen edges and dock/undock. Preserve focus/glide entry. Verify menu fitting in Compact and no drag/glide leakage.
7. Separately complete extension/reopen persistence and the unfinished private importer, using synthetic vocabulary first. The private 1,901-entry seed stays excluded from source, packages, logs and screenshots. Inspect uncertain writes before resuming. No device reboot or import success is claimed here.

Do not close this task on source tests. After two identical failures reassess; after three approaches require materially new evidence. Preserve installed data and the built-in fallback. Previous artifacts remain available for controlled recovery under normal version/signing rules; never uninstall to force a downgrade.

Sources: [Huawei IME engine](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inputmethodengine/), [input method management](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inputmethod/), [input devices](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inputdevice/). API 21 declarations and real DevEco compilation establish API availability, not vendor event delivery.
