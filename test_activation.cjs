// Actual extension/controller source, mocked native framework. No PDF or user data.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
const root=path.resolve(process.env.BARLEYBOARD_SOURCE||__dirname,'app/entry/src/main/ets');
const events=[],callbacks=new Map();let deviceListener,echoNextHide=false;
global.AppStorage={setOrCreate:()=>{}};
const panelEvents=new Map();
const panel={on:(n,f)=>panelEvents.set(n,f),off:n=>panelEvents.delete(n),resize:async()=>{},moveTo:async()=>{},setUiContent:async()=>{},changeFlag:()=>{},startMoving:()=>{},show:async()=>{events.push('show');panelEvents.get('show')?.();},hide:async()=>{events.push('hide');panelEvents.get('hide')?.();if(echoNextHide){echoNextHide=false;await new Promise(resolve=>setTimeout(()=>{callbacks.get('keyboardHide')();resolve();},1));}}};
const delegate={on:()=>{},off:()=>{}};
const engine={on:(name,fn)=>callbacks.set(name,fn),off:()=>{},createPanel:async()=>panel,destroyPanel:async()=>{}};
class Base { constructor(){this.context={resourceManager:{getRawFileContentSync:()=>new Uint8Array()}};} }
const kits={'@kit.PerformanceAnalysisKit':{hilog:{info:()=>{}}},
 '@kit.ArkData':{preferences:{getPreferencesSync:()=>({getSync:(_,fallback)=>fallback,putSync:()=>{},flush:async()=>{}})}},
 '@kit.IMEKit':{InputMethodExtensionAbility:Base,inputMethodEngine:{getInputMethodAbility:()=>engine,getKeyboardDelegate:()=>delegate,PanelType:{SOFT_KEYBOARD:0},PanelFlag:{FLG_FLOATING:1,FLG_FIXED:0},PATTERN_TEXT:0,PATTERN_NULL:-1},inputMethod:{getSetting:()=>({on:()=>{},off:()=>{}}),getCurrentInputMethod:()=>({name:'dev.foldae.englishkeyboard'})}},
 '@kit.ArkTS':{util:{TextDecoder:{create:()=>({decodeToString:()=>''})}}},
 '@kit.ArkUI':{display:{getDefaultDisplaySync:()=>({width:3240,height:2160,densityPixels:1.95}),on:()=>{},off:()=>{}}},
 '@kit.InputKit':{KeyCode:{KEYCODE_A:2017,KEYCODE_E:2021,KEYCODE_M:2029,KEYCODE_Q:2033,KEYCODE_Z:2042},inputDevice:{KeyboardType:{ALPHABETIC_KEYBOARD:2},getDeviceList:async()=>[],getKeyboardType:async()=>2,on:(_,fn)=>{deviceListener=fn},off:()=>{}}}
};
const cache=new Map();
function load(file){
 file=path.resolve(file);if(cache.has(file))return cache.get(file).exports;
 const m={exports:{}};cache.set(file,m);
 const js=ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText;
 new Function('require','module','exports',js)((name)=>{
  if(name==='libbarleytab.so')return {default:{pressTab:()=>{throw Error('Unexpected Tab in activation test')}}};
  if(kits[name])return kits[name];
  if(name.endsWith('/KeySound'))return {KeySound:{initialize:()=>{},dispose:()=>{}}};
  if(name.endsWith('/Lexicon'))return {Lexicon:{engine:{loadTSV:()=>{}},ready:false}};
  const base=path.resolve(path.dirname(file),name);
  return load(['.ts','.ets'].map(ext=>base+ext).find(f=>fs.existsSync(f)));
 },m,m.exports);return m.exports;
}
const IME=load(path.join(root,'ime/EnglishInputMethod.ets')).default;
const {FloatingPanel}=load(path.join(root,'ime/FloatingPanel.ets'));
const tick=()=>new Promise(r=>setTimeout(r,20));
const count=()=>events.filter(e=>e==='show').length;
function client(pattern=0,probe=async()=>0){return {getEditorAttribute:async()=>({inputPattern:pattern,isTextPreviewSupported:true}),getTextIndexAtCursor:probe,finishTextPreview:async()=>{}};}
function emit(name,...args){callbacks.get(name)(...args);}
(async()=>{
 const passed=[];const ime=new IME();ime.onCreate();await tick();
 echoNextHide=true;emit('inputStart',{},client());await Promise.resolve();emit('keyboardShow');await tick();assert.equal(events.at(-1),'show','Notes cold attach/show must not be cancelled by redundant native hide');passed.push('Notes cold attach/show survives native hide acknowledgement ordering');
 echoNextHide=true;emit('inputStart',{},client());await Promise.resolve();emit('keyboardShow');await tick();assert.equal(events.at(-1),'show','Notes title-to-body transition must survive own in-flight hide');passed.push('Notes visible editor transition survives own hide acknowledgement');echoNextHide=false;emit('inputStop');await tick();events.length=0;
 emit('keyboardShow');await tick();assert.equal(count(),0);passed.push('orphan show without input client stays hidden');
 emit('inputStart',{},client());await tick();assert.equal(count(),0);passed.push('attachment does not inherit previous orphan show request');
 emit('keyboardShow');await tick();assert(count()>0);passed.push('explicit show for live editable attachment opens');
 let before=count();emit('inputStart',{},client());await tick();assert.equal(count(),before);passed.push('new attachment alone cannot initiate panel display or hide a transitioning editor');
 deviceListener({});await tick();assert.equal(count(),before);passed.push('device change during read-only viewing cannot manufacture a show request');
 emit('inputStop');emit('keyboardShow');await tick();assert.equal(count(),before);passed.push('stop then stale show cannot resurrect panel');
 emit('inputStart',{},client(0,async()=>{throw Error('client detached')}));emit('keyboardShow');await tick();assert.equal(count(),before);assert.equal(events.at(-1),'hide');passed.push('stale client whose live cursor request fails remains hidden');
 emit('inputStart',{},client(0,async()=>-1));emit('keyboardShow');await tick();assert.equal(count(),before);passed.push('invalid cursor metadata is not treated as active editing');
 for(const [label,pattern] of [['search',0],['annotation',-1],['fillable numeric form',2]]){
  emit('inputStop');emit('inputStart',{},client(pattern));emit('keyboardShow');await tick();assert(count()>before);before=count();passed.push('legitimate PDF '+label+' attachment remains available');
 }
 emit('keyboardHide');await tick();deviceListener({});await tick();assert.equal(count(),before);passed.push('hide request remains hidden across unrelated events');
 let resolveOld;emit('inputStart',{},client(0,()=>new Promise(resolve=>{resolveOld=resolve})));emit('keyboardShow');await tick();
 emit('inputStart',{},client());resolveOld(0);await tick();assert.equal(count(),before);passed.push('old asynchronous validation cannot open a newer attachment');
 emit('keyboardShow');await tick();await FloatingPanel.current.close();before=count();emit('keyboardShow');await tick();assert.equal(count(),before);passed.push('valid show requests do not defeat manual Close latch');
 emit('keyboardHide');await tick();assert.equal(count(),before);passed.push('hide acknowledgement alone cannot reopen Close');
 emit('keyboardShow');await tick();assert(count()>before);passed.push('new framework show after hide acknowledgement reopens');
 before=count();
 emit('inputStop');emit('inputStart',{},client());emit('keyboardShow');await tick();assert(count()>before);passed.push('fresh editing session after stop can reopen');
 before=count();emit('inputStop');emit('inputStart',{},client(0,()=>new Promise(()=>{})));emit('keyboardShow');await new Promise(r=>setTimeout(r,580));assert.equal(count(),before);passed.push('nonresponsive editor probe is bounded and does not reveal panel');
 ime.onDestroy();
 const report={scope:'Actual extension and panel source with mocked framework; NOT physical PDF reader proof',passed:passed.length,tests:passed};
 if(!process.env.BARLEYBOARD_SOURCE)fs.writeFileSync(path.join(__dirname,'evidence/activation-results.json'),JSON.stringify(report,null,2)+'\n');
 console.log(JSON.stringify(report,null,2));
})().catch(e=>{console.error(e);process.exitCode=1});
