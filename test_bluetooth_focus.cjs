// Actual IME/controller source with a framework-owned panel, not only app.show().
// Synthetic editor metadata only; no device, Bluetooth scan, or user text.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
const root=path.resolve(process.env.BARLEYBOARD_SOURCE||__dirname,'app/entry/src/main/ets');
const tick=()=>new Promise(r=>setTimeout(r,15));
function harness(attached=true,initialQuery=null){
 const callbacks=new Map(),panelCallbacks=new Map(),cache=new Map(),events=[];
 let ids=attached?[7]:[],deviceListener,visible=false,showDelay=null,listQuery=initialQuery;
 global.AppStorage={setOrCreate:()=>{}};
 const nativeShow=()=>{visible=true;events.push('framework-show');panelCallbacks.get('show')?.();};
 const nativeHide=()=>{visible=false;events.push('framework-hide');panelCallbacks.get('hide')?.();};
 const panel={on:(n,f)=>panelCallbacks.set(n,f),off:(n,f)=>{if(panelCallbacks.get(n)===f)panelCallbacks.delete(n)},
  resize:async()=>{},moveTo:async()=>{},setUiContent:async()=>{},changeFlag:()=>{},startMoving:()=>{},
  show:async()=>{events.push('app-show');if(showDelay)await showDelay;nativeShow();},
  hide:async()=>{events.push('app-hide');nativeHide();}};
 const engine={on:(n,f)=>callbacks.set(n,f),off:n=>callbacks.delete(n),createPanel:async()=>panel,destroyPanel:async()=>{}};
 class Base{constructor(){this.context={resourceManager:{getRawFileContentSync:()=>new Uint8Array()}};}}
 const kits={'@kit.PerformanceAnalysisKit':{hilog:{info:()=>{}}},
  '@kit.ArkData':{preferences:{getPreferencesSync:()=>({getSync:(_,fallback)=>fallback,putSync:()=>{},flush:async()=>{}})}},
  '@kit.IMEKit':{InputMethodExtensionAbility:Base,inputMethodEngine:{getInputMethodAbility:()=>engine,getKeyboardDelegate:()=>({on:()=>{},off:()=>{}}),PanelType:{SOFT_KEYBOARD:0},PanelFlag:{FLG_FLOATING:1,FLG_FIXED:0},PATTERN_TEXT:0,PATTERN_NULL:-1},inputMethod:{getSetting:()=>({on:()=>{},off:()=>{}}),getCurrentInputMethod:()=>({name:'dev.foldae.englishkeyboard'})}},
  '@kit.ArkTS':{util:{TextDecoder:{create:()=>({decodeToString:()=>''})}}},
  '@kit.ArkUI':{display:{getDefaultDisplaySync:()=>({width:3240,height:2160,densityPixels:1.95}),on:()=>{},off:()=>{}}},
  '@kit.InputKit':{KeyCode:{KEYCODE_A:2017,KEYCODE_E:2021,KEYCODE_M:2029,KEYCODE_Q:2033,KEYCODE_Z:2042},inputDevice:{KeyboardType:{ALPHABETIC_KEYBOARD:2},getDeviceList:()=>listQuery?listQuery():Promise.resolve([...ids]),getKeyboardType:async()=>2,on:(_,f)=>{deviceListener=f},off:()=>{deviceListener=undefined}}}
 };
 function load(file){
  if(cache.has(file))return cache.get(file).exports;const m={exports:{}};cache.set(file,m);
  const js=ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText;
  new Function('require','module','exports',js)(name=>{
   if(kits[name])return kits[name];
   if(name==='libbarleytab.so')return {default:{pressTab:()=>{throw Error('unexpected Tab')}}};
   if(name.endsWith('/KeySound'))return {KeySound:{initialize:()=>{},dispose:()=>{}}};
   if(name.endsWith('/Lexicon'))return {Lexicon:{engine:{loadTSV:()=>{}},ready:false}};
   const base=path.resolve(path.dirname(file),name);return load(['.ts','.ets'].map(e=>base+e).find(f=>fs.existsSync(f)));
  },m,m.exports);return m.exports;
 }
 const IME=load(path.join(root,'ime/EnglishInputMethod.ets')).default;
 const Session=load(path.join(root,'ime/Session.ets')).Session;
 const FloatingPanel=load(path.join(root,'ime/FloatingPanel.ets')).FloatingPanel;
 const ime=new IME();ime.onCreate();
 const client={getEditorAttribute:async()=>({inputPattern:0,isTextPreviewSupported:true}),getTextIndexAtCursor:async()=>0,finishTextPreview:async()=>{}};
 return {events,panelCallbacks,ime,client,Session,FloatingPanel,nativeShow,nativeHide,
  get visible(){return visible},emit:(n,...a)=>callbacks.get(n)?.(...a),
  focus(){callbacks.get('inputStart')({},client);callbacks.get('keyboardShow')();},
  attach(value,notify=true){ids=value?[7]:[];if(notify)deviceListener?.({type:value?'add':'remove',deviceId:7});},
  query(f){listQuery=f},delayShow(p){showDelay=p},dispose(){ime.onDestroy()}};
}
(async()=>{
 const passed=[];
 let finishInitial;
 let cold=harness(true,()=>new Promise(r=>{finishInitial=r}));await tick();cold.nativeShow();await tick();assert(!cold.visible);
 finishInitial([7]);await tick();cold.focus();cold.nativeShow();await tick();assert(!cold.visible);cold.dispose();
 passed.push('native reveal during initial hardware enumeration stays suppressed');
 let h=harness(true);await tick();h.focus();await tick();h.nativeShow();await tick();
 assert.equal(h.visible,false,'already-connected physical keyboard must hide framework-owned popup');
 passed.push('already-connected startup dismisses OS-owned panel reveal');
 for(const kind of ['ordinary input','contenteditable']){
  // Both reach the IME as editable clients; the platform mock does not prove DOM behavior.
  for(let i=0;i<12;i++){
   h.emit('inputStop');h.focus();h.nativeShow();await tick();
   assert.equal(h.visible,false,kind+' repeated field tap reopened keyboard');
   assert.equal(h.Session.client,h.client,'hardware suppression detached editor');
  }
  passed.push(kind+': 12 repeated fresh attach/show/reveal sequences remain hidden and attached');
 }
 h.emit('keyboardShow');await tick();h.nativeShow();await tick();assert(!h.visible);
 passed.push('same editor duplicate show and panel reveal remain hidden');
 h.attach(false);h.focus();await tick();assert(h.visible);assert.equal(h.Session.client,h.client);
 passed.push('Bluetooth disconnect restores normal keyboard on editable focus');
 h.attach(true);await tick();assert(!h.visible);assert.equal(h.Session.client,h.client);
 passed.push('Bluetooth connect hides without detaching hardware typing client');
 h.nativeShow();await tick();assert(!h.visible);
 passed.push('subsequent system reveal after connect is also suppressed');
 h.attach(false);h.focus();await tick();assert(h.visible);h.nativeHide();h.emit('keyboardHide');await tick();
 h.focus();await tick();assert(h.visible);passed.push('framework hide and fresh focus recover with Bluetooth absent');
 h.attach(true,false);h.emit('keyboardShow');await tick();h.nativeShow();await tick();assert(!h.visible);
 passed.push('field show refresh catches physical keyboard even if add notification was missed');
 h.query(()=>Promise.reject(Error('synthetic unavailable')));h.emit('keyboardShow');await tick();h.nativeShow();await tick();assert(!h.visible);
 passed.push('failed enumeration cannot authorize native panel reveal');
 h.dispose();assert.equal(h.panelCallbacks.size,0);passed.push('native visibility subscriptions removed on destruction');
 h=harness(false);await tick();h.focus();await tick();assert(h.visible);
 h.nativeHide();h.emit('keyboardHide');await tick();let release;
 h.delayShow(new Promise(r=>{release=r}));h.focus();await tick();h.attach(true);release();await tick();assert(!h.visible);
 passed.push('late native show completion cannot override newly connected keyboard');h.dispose();
 h=harness(false);await tick();h.focus();await tick();assert(h.visible);let resolveList;
 h.query(()=>new Promise(r=>{resolveList=r}));h.attach(true);await tick();assert(!h.visible,'pending hardware topology change must invalidate stale absence');
 resolveList([7]);await tick();h.nativeShow();await tick();assert(!h.visible);
 passed.push('device change invalidates cached absence while classification is pending');h.dispose();
 h=harness(true);await tick();h.query(()=>new Promise(()=>{}));h.focus();h.nativeShow();await new Promise(r=>setTimeout(r,550));assert(!h.visible);
 passed.push('bounded hardware-query timeout stays suppressed');h.dispose();
 const report={scope:'Mac actual-source framework simulation; not Huawei/Beaniebot runtime proof',passed:passed.length,tests:passed};
 console.log(JSON.stringify(report,null,2));
})().catch(e=>{console.error(e);process.exitCode=1});
