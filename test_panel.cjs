// Runs the actual portable/controller source against fake platform boundaries on the Mac.
// No device, personal vocabulary, editor text, or Bluetooth scan is accessed.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require(path.join(process.env.DEVECO_HOME||'/Applications/DevEco-Studio.app/Contents','tools/hvigor/hvigor/node_modules/typescript'));
const root=path.join(__dirname,'app/entry/src/main/ets');
const values=new Map();global.AppStorage={setOrCreate:(k,v)=>values.set(k,v)};
let ids=[],type=2,listQuery=null,listener=null,screen={width:3240,height:2160,densityPixels:1.95};
const input={KeyboardType:{ALPHABETIC_KEYBOARD:2},on:(_,cb)=>{listener=cb},off:(_,cb)=>{if(listener===cb)listener=null},getDeviceList:()=>listQuery?listQuery():Promise.resolve(ids),getKeyboardType:()=>Promise.resolve(type)};
let displayListener=null;
const kits={'@kit.InputKit':{inputDevice:input},'@kit.ArkUI':{display:{getDefaultDisplaySync:()=>screen,on:(_,cb)=>{displayListener=cb},off:()=>{displayListener=null}}},'@kit.IMEKit':{inputMethodEngine:{PanelFlag:{FLG_FLOATING:1,FLG_FIXED:0}}}};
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
const results=[];function test(name,fn){fn();results.push(name)}
const tick=()=>new Promise(r=>setTimeout(r,10));
(async()=>{
 test('size cycle is Large Compact Sliver Large',()=>{assert.equal(nextPanelSize(S.Large),S.Compact);assert.equal(nextPanelSize(S.Compact),S.Sliver);assert.equal(nextPanelSize(S.Sliver),S.Large)});
 test('full-size presets unchanged; sliver tiny',()=>{assert.deepEqual(panelDimensions(S.Large),[920,408]);assert.deepEqual(panelDimensions(S.Compact),[600,300]);assert.deepEqual(panelDimensions(S.Sliver),[72,44])});
 const p=new PanelPolicy();
 test('unknown hardware never auto-expands',()=>{p.editorStarted();assert.equal(p.size,S.Sliver)});
 test('absent hardware restores preferred full size',()=>{p.hardwareChanged(H.Absent);assert.equal(p.size,S.Large)});
 test('connecting keyboard collapses explicit full size',()=>{p.select(S.Compact);p.hardwareChanged(H.Present);assert.equal(p.size,S.Sliver)});
 test('explicit expansion survives duplicate show/device events',()=>{p.select(S.Large);p.hardwareChanged(H.Present);p.autoShow();assert.equal(p.size,S.Large)});
 test('new editor with physical keyboard collapses again',()=>{p.editorStarted();assert.equal(p.size,S.Sliver)});
 test('disconnect restores last explicitly selected size',()=>{p.hardwareChanged(H.Absent);assert.equal(p.size,S.Large)});
 test('manually selected sliver remains preferred without hardware',()=>{p.select(S.Sliver);p.editorStarted();assert.equal(p.size,S.Sliver)});
 let g=new GripGesture();
 test('single grip tap never cycles or inserts',()=>{g.down(1,10,10,1000);assert.equal(g.up(1,10,10,1050),A.None)});
 test('double tap cycles once on lift',()=>{g.down(1,11,11,1150);assert.equal(g.up(1,11,11,1200),A.Cycle);assert.equal(g.up(1,11,11,1201),A.None)});
 test('long press is not double tap',()=>{g.down(1,10,10,1300);assert.equal(g.up(1,10,10,2000),A.None)});
 test('drag slop triggers native capture once and cancels pending tap',()=>{g.down(1,10,10,2200);assert.equal(g.move(1,14,10),A.None);assert.equal(g.move(1,19,10),A.StartDrag);assert.equal(g.move(1,30,10),A.None);assert.equal(g.up(1,30,10,2250),A.None)});
 test('cancel/multitouch does not leave pending double tap',()=>{g.down(1,10,10,3000);g.up(1,10,10,3050);g.cancel();g.down(2,10,10,3100);assert.equal(g.up(2,10,10,3150),A.None)});
 test('wrong pointer cannot complete gesture',()=>{g=new GripGesture();g.down(1,1,1,4000);assert.equal(g.move(2,20,20),A.None);assert.equal(g.up(2,1,1,4050),A.None)});
 test('separated taps do not cycle',()=>{g=new GripGesture();g.down(1,1,1,5000);g.up(1,1,1,5050);g.down(1,1,1,5500);assert.equal(g.up(1,1,1,5550),A.None)});
 const events=[];let visible=true;
 const panel={resize:async(w,h)=>{events.push(['resize',w,h])},moveTo:async(x,y)=>events.push(['move',x,y]),hide:async()=>events.push(['hide']),show:async()=>events.push(['show']),changeFlag:f=>events.push(['flag',f]),startMoving:()=>events.push(['drag'])};
 ids=[1];const f=new FloatingPanel(panel,()=>visible);await f.initialize();
 test('initial attached keyboard lays out only sliver',()=>{assert.deepEqual(events.find(e=>e[0]==='resize'),['resize',140,85]);assert.equal(values.get('panelSliver'),true);assert(!events.some(e=>e[0]==='show'))});
 await f.show();test('show keeps attached-keyboard sliver',()=>{assert.equal(values.get('panelSliver'),true);assert.equal(events.at(-1)[0],'show')});
 await f.cycle();test('double-tap cycle from sliver explicitly expands',()=>assert.equal(values.get('panelSliver'),false));
 await f.show();test('duplicate show preserves explicit large override',()=>assert.equal(values.get('panelCompact'),false));
 await f.cycle();test('second cycle uses exact Compact physical dimensions',()=>assert.deepEqual(events.filter(e=>e[0]==='resize').at(-1),['resize',1170,585]));
 await f.cycle();test('third cycle returns tiny floating mode',()=>assert.equal(values.get('panelSliver'),true));
 await f.setSize(S.Large);await f.toggle();test('explicit docking remains supported',()=>assert.equal(values.get('panelDocked'),true));
 await f.setSize(S.Sliver);test('sliver exits docking without stealing editor focus',()=>{assert.equal(values.get('panelDocked'),false);assert.equal(values.get('panelSliver'),true);assert.equal(events.at(-1)[0],'show')});
 f.editorStarted();await f.show();test('editor change reapplies hardware-aware sliver',()=>assert.equal(values.get('panelSliver'),true));
 ids=[];listener({type:'remove',deviceId:1});await tick();await f.show();test('hot removal applies no-keyboard preference',()=>assert.equal(values.get('panelSliver'),true));
 await f.setSize(S.Compact);ids=[2];listener({type:'add',deviceId:2});await tick();await f.show();test('hot add collapses existing compact panel',()=>assert.equal(values.get('panelSliver'),true));
 ids=[1,2];listener({type:'remove',deviceId:3});await tick();await f.show();test('removing unrelated device does not lose remaining keyboard',()=>assert.equal(values.get('panelSliver'),true));
 visible=false;const before=events.filter(e=>e[0]==='show').length;await f.show();test('late async result cannot show hidden editor',()=>assert.equal(events.filter(e=>e[0]==='show').length,before));
 visible=true;listQuery=()=>Promise.reject(new Error('synthetic failure'));await f.show();test('enumeration failure degrades to sliver',()=>assert.equal(values.get('panelSliver'),true));
 listQuery=()=>new Promise(()=>{});const start=Date.now();await f.show();test('enumeration timeout stays bounded and does not expand',()=>{assert(Date.now()-start<900);assert.equal(values.get('panelSliver'),true)});
 listQuery=null;ids=[];type=3;ids=[9];await f.show();test('non-alphabetic device is not a full keyboard',()=>assert.equal(f.hardware.state,H.Absent));
 const mutations=events.length;f.dispose();await f.cycle();test('disposed panel cannot mutate and subscriptions are removed',()=>{assert.equal(events.length,mutations);assert.equal(listener,null);assert.equal(displayListener,null)});
 let resolveOld;listQuery=()=>new Promise(resolve=>{resolveOld=resolve});const seen=[];const h=new HardwareKeyboard(s=>seen.push(s));const old=h.refresh();listQuery=null;ids=[1];type=2;await h.refresh();resolveOld([]);await old;test('stale enumeration result cannot overwrite newer hardware state',()=>assert.equal(h.state,H.Present));h.dispose();
 const report={scope:'Mac synthetic source/controller tests with fake platform boundaries; NOT hardware/ArkUI proof',passed:results.length,tests:results};fs.mkdirSync(path.join(__dirname,'evidence'),{recursive:true});fs.writeFileSync(path.join(__dirname,'evidence/panel-results.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report,null,2));
})().catch(e=>{console.error(e);process.exitCode=1});
