// SPDX-License-Identifier: Apache-2.0
#pragma once
#include <multimodalinput/oh_input_manager.h>
namespace barley {
// No arbitrary key, pointer, text, or background event injection API is exported.
// The authorization callback never sends a delayed key into a different window.
inline void AuthorizationChanged(Input_InjectionStatus) {}
inline int PressTab(bool &requested) {
  Input_InjectionStatus status = UNAUTHORIZED;
  int result = OH_Input_QueryAuthorizedStatus(&status);
  if (result != INPUT_SUCCESS) return result;
  if (status != AUTHORIZED) {
    if (requested || status == AUTHORIZING) return -2;
    requested = true; // At most one prompt per process; never replay after denial.
    result = OH_Input_RequestInjection(AuthorizationChanged);
    return result == INPUT_SUCCESS ? -1 : result;
  }
  Input_KeyEvent *event = OH_Input_CreateKeyEvent();
  if (!event) return -3;
  OH_Input_SetKeyEventKeyCode(event, KEYCODE_TAB);
  OH_Input_SetKeyEventAction(event, KEY_ACTION_DOWN);
  const int down = OH_Input_InjectKeyEvent(event);
  // Always release, even after an uncertain DOWN result. Never retry DOWN.
  OH_Input_SetKeyEventAction(event, KEY_ACTION_UP);
  const int up = OH_Input_InjectKeyEvent(event);
  OH_Input_DestroyKeyEvent(&event);
  return down != INPUT_SUCCESS ? down : up;
}
}
