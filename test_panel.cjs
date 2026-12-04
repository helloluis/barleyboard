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
 test('unknown hardware hides panel entirely',()=>{p.editorStarted();assert(!p.shouldShow())});
 test('absent hardware permits preferred manual size',()=>{p.hardwareChanged(H.Absent);assert(p.shouldShow());assert.equal(p.size,S.Large)});
 test('hardware attachment hides without altering manual preference',()=>{p.select(S.Compact);p.hardwareChanged(H.Present);assert(!p.shouldShow());assert.equal(p.size,S.Compact)});
 test('manual size or duplicate show never overrides another keyboard',()=>{p.select(S.Large);p.autoShow();assert(!p.shouldShow())});
 test('hardware removal restores availability, not a forced size',()=>{p.hardwareChanged(H.Absent);assert(p.shouldShow());assert.equal(p.size,S.Large)});
 test('Close survives repeated start/show and hardware churn in same session',()=>{p.close();p.editorStarted();p.autoShow();p.hardwareChanged(H.Present);p.hardwareChanged(H.Absent);assert(!p.shouldShow())});
 test('new session after stop releases Close latch',()=>{p.editorStopped();assert(!p.shouldShow());p.editorStarted();assert(p.shouldShow())});
 test('other IME hides; clearing it requires active session',()=>{p.otherKeyboard(true);assert(!p.shouldShow());p.editorStopped();p.otherKeyboard(false);assert(!p.shouldShow());p.editorStarted();assert(p.shouldShow())});
 test('manual sliver remains an available third size',()=>{p.select(S.Sliver);assert(p.shouldShow());assert.equal(p.size,S.Sliver)});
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
 ids=[1];const f=new FloatingPanel(panel,()=>visible,async()=>true);await f.initialize();f.editorStarted();await f.show();
 test('attached hardware receives no panel show, including sliver',()=>{assert(!events.some(e=>e[0]==='show'));assert(!events.some(e=>e[0]==='hide'))});
 await f.cycle();await f.show();test('size cycling cannot override physical keyboard hiding',()=>assert(!events.some(e=>e[0]==='show')));
 ids=[];listener({type:'remove',deviceId:1});await tick();await f.show();
 test('removal restores chosen Compact size',()=>{assert.equal(events.at(-1)[0],'show');assert.deepEqual(events.filter(e=>e[0]==='resize').at(-1),['resize',1170,585])});
 await f.cycle();test('manual sliver still works',()=>assert.equal(values.get('panelSliver'),true));
 await f.cycle();test('manual Large dimensions retained',()=>assert.deepEqual(events.filter(e=>e[0]==='resize').at(-1),['resize',1794,795]));
 await f.toggle();test('docking remains optional',()=>assert.equal(values.get('panelDocked'),true));
 await f.setSize(S.Sliver);test('sliver exits docking',()=>assert.equal(values.get('panelDocked'),false));
 await f.close();let count=events.filter(e=>e[0]==='show').length;f.editorStarted();await f.show();displayListener(0);await tick();
 test('Close survives repeated editorStart/show and display changes',()=>{assert.equal(events.filter(e=>e[0]==='show').length,count);assert.equal(events.filter(e=>e[0]==='hide').at(-1)[0],'hide')});
 f.editorStopped();f.editorStarted();await f.show();test('real session end then focus allows reopen',()=>assert(events.filter(e=>e[0]==='show').length>count));
 f.otherKeyboard(true);await tick();count=events.filter(e=>e[0]==='show').length;await f.show();await f.toggle();
 test('other IME stays hidden through show/dock requests',()=>assert.equal(events.filter(e=>e[0]==='show').length,count));
 f.otherKeyboard(false);await tick();test('selected again can reopen in active session',()=>assert(events.filter(e=>e[0]==='show').length>count));
 ids=[2];listener({type:'add',deviceId:2});await tick();await f.show();test('hot add hides entire panel',()=>assert.equal(events.at(-1)[0],'hide'));
 ids=[1,2];listener({type:'remove',deviceId:3});await tick();await f.show();test('unrelated removal cannot reveal panel with keyboard remaining',()=>assert.equal(events.at(-1)[0],'hide'));
 visible=false;const before=events.filter(e=>e[0]==='show').length;await f.show();test('late async result cannot show hidden editor',()=>assert.equal(events.filter(e=>e[0]==='show').length,before));
 visible=true;listQuery=()=>Promise.reject(new Error('synthetic failure'));await f.show();test('enumeration failure hides instead of stealing screen',()=>assert.equal(events.at(-1)[0],'hide'));
 listQuery=()=>new Promise(()=>{});const start=Date.now();await f.show();test('enumeration timeout stays bounded and hidden',()=>{assert(Date.now()-start<900);assert.equal(events.at(-1)[0],'hide')});
 listQuery=null;ids=[];type=3;ids=[9];await f.show();test('non-alphabetic device is not a full keyboard',()=>assert.equal(f.hardware.state,H.Absent));
 f.editorStopped();await tick();count=events.filter(e=>e[0]==='show').length;await f.show();test('stopped editor cannot resurrect panel',()=>assert.equal(events.filter(e=>e[0]==='show').length,count));
 const mutations=events.length;f.dispose();await f.cycle();test('disposed panel cannot mutate and subscriptions are removed',()=>{assert.equal(events.length,mutations);assert.equal(listener,null);assert.equal(displayListener,null)});
 let resolveOld;listQuery=()=>new Promise(resolve=>{resolveOld=resolve});const seen=[];const h=new HardwareKeyboard(s=>seen.push(s));const old=h.refresh();listQuery=null;ids=[1];type=2;await h.refresh();resolveOld([]);await old;test('stale enumeration result cannot overwrite newer hardware state',()=>assert.equal(h.state,H.Present));h.dispose();
 const report={scope:'Mac synthetic source/controller tests with fake platform boundaries; NOT hardware/ArkUI proof',passed:results.length,tests:results};fs.mkdirSync(path.join(__dirname,'evidence'),{recursive:true});fs.writeFileSync(path.join(__dirname,'evidence/panel-results.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report,null,2));
})().catch(e=>{console.error(e);process.exitCode=1});
