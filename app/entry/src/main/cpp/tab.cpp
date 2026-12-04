// SPDX-License-Identifier: Apache-2.0
#include "napi/native_api.h"
#include "TabKey.h"
static bool requested = false;
static napi_value PressTab(napi_env env, napi_callback_info) {
  napi_value value;
  napi_create_int32(env, barley::PressTab(requested), &value);
  return value;
}
static napi_value Init(napi_env env, napi_value exports) {
  napi_property_descriptor properties[] = {
    {"pressTab", nullptr, PressTab, nullptr, nullptr, nullptr, napi_default, nullptr}
  };
  napi_define_properties(env, exports, 1, properties);
  return exports;
}
static napi_module module = {1, 0, nullptr, Init, "barleytab", nullptr, {0}};
extern "C" __attribute__((constructor)) void RegisterBarleyTab() { napi_module_register(&module); }
