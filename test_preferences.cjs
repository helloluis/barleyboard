// Runs the actual portable/controller source against fake platform boundaries on the Mac.
// No device, personal vocabulary, editor text, or Bluetooth scan is accessed.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require(path.join(process.env.DEVECO_HOME||'/Applications/DevEco-Studio.app/Contents','tools/hvigor/hvigor/node_modules/typescript'));
const root=path.join(__dirname,'app/entry/src/main/ets');
const values=new Map();global.AppStorage={setOrCreate:(k,v)=>values.set(k,v)};
let ids=[],type=2,listQuery=null,listener=null,screen={width:3240,height:2160,densityPixels:1.95};
const input={KeyboardType:{UNKNOWN:1,ALPHABETIC_KEYBOARD:2},on:(_,cb)=>{listener=cb},off:(_,cb)=>{if(listener===cb)listener=null},getDeviceList:()=>listQuery?listQuery():Promise.resolve(ids),getKeyboardType:()=>Promise.resolve(type)};
let displayListener=null,rectListener=null;let nativeRect={left:0,top:0,width:0,height:0};
const ownWindow={on:(_,cb)=>{rectListener=cb},off:()=>{rectListener=null},getWindowProperties:()=>({windowRect:{...nativeRect}})};
const kits={'@kit.PerformanceAnalysisKit':{hilog:{info:()=>{}}},'@kit.InputKit':{KeyCode:{KEYCODE_A:2017,KEYCODE_E:2021,KEYCODE_M:2029,KEYCODE_Q:2033,KEYCODE_Z:2042},inputDevice:input},'@kit.ArkUI':{window:{findWindow:()=>ownWindow,RectChangeReason:{DRAG_END:6}},display:{getDefaultDisplaySync:()=>screen,on:(_,cb)=>{displayListener=cb},off:()=>{displayListener=null}}},'@kit.IMEKit':{inputMethodEngine:{PanelFlag:{FLG_FLOATING:1,FLG_FIXED:0}}}};
const cache=new Map();
function load(file){
 file=path.resolve(file);if(cache.has(file))return cache.get(file).exports;
 const m={exports:{}};cache.set(file,m);
 const js=ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText;
 new Function('require','module','exports',js)((name)=>{
  if(kits[name])return kits[name];const base=path.resolve(path.dirname(file),name);
  const target=['.ts','.ets'].map(ext=>base+ext).find(f=>fs.existsSync(f));assert(target,'Unexpected import '+name);return load(target);
 },m,m.exports);return m.exports;
}
const {PanelSize:S,HardwareState:H,PanelPolicy, nextPanelSize,panelDimensions}=load(path.join(root,'core/PanelPolicy.ts'));
const {GripGesture,GripAction:A}=load(path.join(root,'core/GripGesture.ts'));
const {FloatingPanel}=load(path.join(root,'ime/FloatingPanel.ets'));
const {HardwareKeyboard}=load(path.join(root,'ime/HardwareKeyboard.ets'));

const {PanelPreference}=load(path.join(root,'core/PanelPreference.ts'));
let disk=new Map(),writes=0;
kits['@kit.ArkData']={preferences:{getPreferencesSync:()=>({getSync:(key,fallback)=>disk.get(key)??fallback,putSync:(key,v)=>{disk.set(key,v);writes++},flush:async()=>{}})}};
const {PanelPreferences}=load(path.join(root,'ime/PanelPreferences.ets'));
const results=[];
function create(){
 const events=[],callbacks=new Map();
 const panel={on:(k,f)=>callbacks.set(k,f),off:()=>{},resize:async(w,h)=>events.push(['resize',w,h]),moveTo:async()=>{},changeFlag:f=>events.push(['flag',f]),show:async()=>{events.push(['show']);callbacks.get('show')?.()},hide:async()=>callbacks.get('hide')?.()};
 const c=new FloatingPanel(panel,()=>true,async()=>true,new PanelPreferences({}));
 return {c,events};
}
(async()=>{
 for(const value of [null,'garbage','3:f','1:x',false,123]){
  disk.clear();if(value!==null)disk.set('layout-v1',value);
  assert.deepEqual(new PanelPreferences({}).read(),new PanelPreference(S.Large,false));
 }
 results.push('missing/corrupt preference safely defaults without throwing');
 for(const size of [S.Large,S.Compact,S.Sliver]){
  for(const docked of [false,true]){
   disk.clear();disk.set('layout-v1',`${size}:${docked?'d':'f'}`);writes=0;
   let h=create();await h.c.initialize();h.c.editorStarted();await h.c.show();
   const dims=panelDimensions(size),effectiveDock=docked&&size!==S.Sliver;
   assert.equal(h.events[0][0],effectiveDock?'flag':'resize');
   assert.deepEqual(h.events.find(e=>e[0]==='resize'),['resize',effectiveDock?3240:Math.floor(dims[0]*1.95),Math.floor(dims[1]*1.95)]);
   assert(h.events.findIndex(e=>e[0]==='show')>h.events.findIndex(e=>e[0]==='resize'));
   assert.equal(values.get('panelCompact'),size===S.Compact);assert.equal(values.get('panelDocked'),effectiveDock);
   assert.equal(writes,0);h.c.dispose();
   h=create();await h.c.initialize();assert.deepEqual(h.events.find(e=>e[0]==='resize'),['resize',effectiveDock?3240:Math.floor(dims[0]*1.95),Math.floor(dims[1]*1.95)]);h.c.dispose();
  }
 }
 results.push('all size/mode pairs restore before first show and survive controller/process simulation');
 disk.clear();let h=create();await h.c.initialize();h.c.editorStarted();await h.c.show();
 await Promise.all([h.c.setSize(S.Compact),h.c.cycle(),h.c.setSize(S.Compact)]);assert.equal(disk.get('layout-v1'),'1:f');
 results.push('rapid choices serialize and persist final selection');
 await h.c.toggle();assert.equal(disk.get('layout-v1'),'1:d');
 await h.c.setSize(S.Sliver);assert.equal(disk.get('layout-v1'),'2:d');assert.equal(values.get('panelDocked'),false);
 await h.c.setSize(S.Compact);assert.equal(values.get('panelDocked'),true);
 results.push('temporary sliver undocking preserves explicitly selected dock preference');
 const before=writes;ids=[7];listener({});await new Promise(r=>setTimeout(r,20));
 h.c.systemHidden();h.c.otherKeyboard(true);displayListener(0);await new Promise(r=>setTimeout(r,20));
 assert.equal(writes,before);assert.equal(disk.get('layout-v1'),'1:d');
 h.c.dispose();h=create();await h.c.initialize();h.c.editorStarted();await h.c.show();assert(!h.events.some(e=>e[0]==='show'));assert.equal(disk.get('layout-v1'),'1:d');
 results.push('Bluetooth, other IME, system hide and display changes never overwrite choices');
 ids=[];listener({});await new Promise(r=>setTimeout(r,20));assert.equal(values.get('panelDocked'),true);h.c.dispose();
 results.push('hardware disconnect restores stored mode rather than Large floating');
 console.log(JSON.stringify({scope:'Mac actual preference/controller source; mock storage/native boundaries',passed:results.length,tests:results},null,2));
})().catch(e=>{console.error(e);process.exitCode=1});
