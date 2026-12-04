// Synthetic client only. Exercise real Session/WordWriter, no native device or user text.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
const storage=new Map();global.AppStorage={setOrCreate:(k,v)=>storage.set(k,v)};
let tabCalls=0,tabResult=0;
const cache=new Map();
function load(file){
 file=path.resolve(file);if(cache.has(file))return cache.get(file).exports;
 const m={exports:{}};cache.set(file,m);
 const js=ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText;
 new Function('require','module','exports',js)((name)=>{
  if(name==='libbarleytab.so')return {default:{pressTab:()=>{tabCalls++;return tabResult;}}};
  if(name==='@kit.IMEKit')return {inputMethodEngine:{PATTERN_TEXT:0,PATTERN_NULL:-1}};
  const base=path.resolve(path.dirname(file),name);
  return load(['.ts','.ets'].map(ext=>base+ext).find(f=>fs.existsSync(f)));
 },m,m.exports);return m.exports;
}
const {Session}=load(path.join(__dirname,'app/entry/src/main/ets/ime/Session.ets'));
class Client {
 constructor(pattern=0){this.value='';this.pos=0;this.range=null;this.reads=[];this.attr={inputPattern:pattern,isTextPreviewSupported:true};}
 async getEditorAttribute(){return this.attr;}
 async getTextIndexAtCursor(){return this.pos;}
 async getForward(n){assert.equal(n,1);this.reads.push('before');return this.value.slice(Math.max(0,this.pos-n),this.pos);}
 async getBackward(n){assert.equal(n,1);this.reads.push('after');return this.value.slice(this.pos,this.pos+n);}
 async setPreviewText(s){const [a,b]=this.range??[this.pos,this.pos];this.value=this.value.slice(0,a)+s+this.value.slice(b);this.pos=a+s.length;this.range=[a,this.pos];}
 async finishTextPreview(){this.range=null;}
 async insertText(s){this.value=this.value.slice(0,this.pos)+s+this.value.slice(this.pos);this.pos+=s.length;}
 async deleteForward(){this.value=this.value.slice(0,this.pos-1)+this.value.slice(this.pos);this.pos--;}
}
(async()=>{
 const passed=[];let c=new Client();Session.attach(c);await Promise.resolve();
 await Session.word('hello');Session.attributes(c.attr);Session.attach(c);await Session.word('world');
 assert.equal(c.value,'hello world');passed.push('duplicate attributes/start preserve word composition');
 await Session.alternative('work');assert.equal(c.value,'hello work');passed.push('optional correction remains limited to current word');
 await Session.commit();assert.equal(c.range,null);assert.equal(c.value,'hello work');passed.push('Close composition finalization retains all text');
 c=new Client(-1);Session.attach(c);await Promise.resolve();await Session.word('hello');await Session.word('world');
 assert.equal(c.value,'hello world');passed.push('Notes PATTERN_NULL follows same spacing path');
 c=new Client(7);Session.attach(c);await Promise.resolve();await Session.insert('a');assert.deepEqual(c.reads,[]);passed.push('non-plain field taps never retrieve cursor context');
 c=new Client();Session.attach(c);await Promise.resolve();const pending=Session.word('hello');Session.detach();await pending;
 assert.equal(c.value,'');passed.push('detachment cancels queued old-client writes');
 c=new Client();let hidden=0;Session.attach(c,{hide:async()=>{assert.equal(c.range,null);hidden++;}});await Promise.resolve();await Session.word('hello');await Session.close();
 assert.equal(hidden,1);assert.equal(c.value,'hello');passed.push('Close finalizes text then informs framework controller');
 const closing=Session.close();Session.detach();await closing;assert.equal(hidden,1);passed.push('old-session Close cannot hide a new client keyboard');
 c=new Client();Session.attach(c);await Promise.resolve();await Session.word('hello');await Session.literal('42');
 assert.equal(c.value,'hello42');assert.equal(c.range,null);passed.push('literal digits after glide never gain an automatic separator');
 await Session.tab();assert.equal(tabCalls,1);assert.equal(c.value,'hello42');assert.equal(c.range,null);passed.push('Tab finalizes composition and dispatches a key without inserting text');
 tabResult=-1;await Session.tab();assert.equal(c.value,'hello42');assert(storage.get('imeStatus').includes('system prompt'));passed.push('Tab authorization does not fall back to whitespace');
 const before=tabCalls,pendingTab=Session.tab();Session.detach();await pendingTab;assert.equal(tabCalls,before);passed.push('queued Tab cancelled on detach');
 c=new Client();Session.attach(c);await Promise.resolve();c.getTextIndexAtCursor=async()=>{Session.detach();return 0;};
 await Session.tab();assert.equal(tabCalls,before);passed.push('Tab cannot dispatch after editor changes during commit');
 const report={scope:'Mac synthetic client tests; no hardware acceptance',passed:passed.length,tests:passed};
 fs.writeFileSync(path.join(__dirname,'evidence/session-results.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report,null,2));
})().catch(e=>{console.error(e);process.exitCode=1});
