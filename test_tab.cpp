// SPDX-License-Identifier: Apache-2.0
// Real dispatch core, fake OS boundary. Never sends host input.
#include <cassert>
#include <vector>
#include "app/entry/src/main/cpp/TabKey.h"
struct Input_KeyEvent { int code; int action; };
static Input_InjectionStatus status=UNAUTHORIZED;
static int prompts=0,downResult=0,upResult=0,queryResult=0,destroyed=0;
static std::vector<int> events;
extern "C" Input_Result OH_Input_QueryAuthorizedStatus(Input_InjectionStatus* out) { *out=status;return static_cast<Input_Result>(queryResult); }
extern "C" Input_Result OH_Input_RequestInjection(Input_InjectAuthorizeCallback cb) { prompts++;cb(AUTHORIZED);return INPUT_SUCCESS; }
extern "C" Input_KeyEvent* OH_Input_CreateKeyEvent(){return new Input_KeyEvent{};}
extern "C" void OH_Input_DestroyKeyEvent(Input_KeyEvent** e){delete *e;*e=nullptr;destroyed++;}
extern "C" void OH_Input_SetKeyEventKeyCode(Input_KeyEvent* e,int32_t code){e->code=code;}
extern "C" void OH_Input_SetKeyEventAction(Input_KeyEvent* e,int32_t action){e->action=action;}
extern "C" int32_t OH_Input_InjectKeyEvent(const Input_KeyEvent* e){assert(e->code==KEYCODE_TAB);events.push_back(e->action);return e->action==KEY_ACTION_DOWN?downResult:upResult;}
int main(){
 bool requested=false;
 assert(barley::PressTab(requested)==-1 && prompts==1 && events.empty());
 assert(barley::PressTab(requested)==-2 && prompts==1 && events.empty());
 status=AUTHORIZED;assert(barley::PressTab(requested)==0);assert((events==std::vector<int>{KEY_ACTION_DOWN,KEY_ACTION_UP}));assert(destroyed==1);
 events.clear();downResult=201;assert(barley::PressTab(requested)==201);assert(events.size()==2 && events.back()==KEY_ACTION_UP);assert(destroyed==2);
 events.clear();queryResult=201;assert(barley::PressTab(requested)==201 && events.empty());
 queryResult=0;downResult=0;upResult=201;assert(barley::PressTab(requested)==201 && events.size()==2);
}
