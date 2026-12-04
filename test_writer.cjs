// Synthetic editor only: no device text, personal words, credentials or logs.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),cp=require('node:child_process');
const out=path.join(__dirname,'evidence/core-build');fs.mkdirSync(out,{recursive:true});
cp.execFileSync(process.execPath,[path.join(process.env.DEVECO_HOME || '/Applications/DevEco-Studio.app/Contents','tools/hvigor/hvigor/node_modules/typescript/lib/tsc.js'),path.join(__dirname,'app/entry/src/main/ets/core/WordWriter.ts'),'--target','es2020','--module','commonjs','--strict','--outDir',out]);
const {WordWriter}=require(path.join(out,'WordWriter.js'));
class Editor {
 constructor(){this.value='';this.pos=0;this.range=null;this.writes=0;}
 async cursor(){return this.pos;}
 async separatorAfter(){return /^[a-zA-Z0-9]$/.test(this.value[this.pos]??'');}
 async separatorNeeded(){return this.pos>0 && !/[\s([{'"\-\/]/.test(this.value[this.pos-1]);}
 async preview(s){let [a,b]=this.range??[this.pos,this.pos];this.value=this.value.slice(0,a)+s+this.value.slice(b);this.pos=a+s.length;this.range=[a,this.pos];this.writes++;}
 async finish(){this.range=null;}
 async insert(s){this.value=this.value.slice(0,this.pos)+s+this.value.slice(this.pos);this.pos+=s.length;this.writes++;}
 async erase(){if(this.pos){this.value=this.value.slice(0,this.pos-1)+this.value.slice(this.pos);this.pos--;}}
}
(async()=>{
 const passed=[];
 let e=new Editor(),w=new WordWriter(e,true);
 await w.word('hello',1);assert.equal(e.value,'hello');assert(w.canReplace());passed.push('lift inserts without suggestion tap');
 await w.word('hello',1);assert.equal(e.value,'hello');assert.equal(e.writes,1);passed.push('duplicate gesture ignored');
 await w.alternative('help');assert.equal(e.value,'help');await w.alternative('hello');assert.equal(e.value,'hello');passed.push('alternative replaces only owned preview');
 await w.word('world',2);assert.equal(e.value,'hello world');passed.push('successive glides separated once');
 await w.text('.');await w.word('hello',3);assert.equal(e.value,'hello world. hello');passed.push('punctuation has no preceding space');
 await w.text(' ');await w.word('world',4);assert.equal(e.value,'hello world. hello world');passed.push('explicit space is not doubled');
 await w.backspace();assert.equal(e.value,'hello world. hello worl');await w.alternative('danger');assert.equal(e.value,'hello world. hello worl');passed.push('backspace deletes one character and ends alternative ownership');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);await e.finish();e.pos=0;w.selection(0,0);await w.alternative('world');assert.equal(e.value,'hello');passed.push('cursor movement invalidates alternatives');
 e=new Editor();w=new WordWriter(e,false);await w.word('hello',1);await w.alternative('world');assert.equal(e.value,'hello');await w.word('world',2);assert.equal(e.value,'hello world');passed.push('no-preview fallback inserts once; no unsafe replacement');
 e=new Editor();w=new WordWriter(e,true);e.preview=async function(s){await this.insert(s);throw Error('uncertain result');};await assert.rejects(w.word('hello',1));await w.word('hello',1);assert.equal(e.value,'hello');passed.push('uncertain write is not retried');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);
 const originalInsert=e.insert.bind(e);let deferredCursor=null;
 e.insert=async(s)=>{const before=e.pos;await originalInsert(s);deferredCursor=e.pos;e.pos=before;};
 await w.text('.');e.pos=deferredCursor;w.selection(e.pos,e.pos);await w.word('world',2);
 assert.equal(e.value,'hello. world');passed.push('delayed post-insert cursor notification preserves punctuation spacing');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);w.invalidate();await w.word('world',2);
 assert.equal(e.value,'hello world');passed.push('metadata invalidation cannot concatenate consecutive glides');
 e=new Editor();w=new WordWriter(e,false);await w.word('hello',1);w=new WordWriter(e,false);await w.word('world',2);
 assert.equal(e.value,'hello world');passed.push('new writer in same plain field recovers spacing from boundary');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);await w.text(' ');w.invalidate();await w.word('world',2);
 assert.equal(e.value,'hello world');passed.push('boundary recovery does not double explicit whitespace');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);await w.text('.');w.invalidate();await w.word('world',2);
 assert.equal(e.value,'hello. world');passed.push('punctuation boundary survives invalidation');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);await w.backspace();await w.word('world',2);
 assert.equal(e.value,'hell world');passed.push('glide after backspace starts a separated word');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);await e.finish();e.pos=0;w.selection(0,0);await w.word('world',2);
 assert.equal(e.value,'world hello');await w.alternative('help');assert.equal(e.value,'help hello');passed.push('caret at start separates existing word; correction retains safe suffix');
 e=new Editor();w=new WordWriter(e,false);await w.text('(');await w.word('hello',1);await w.text('\n');await w.word('world',2);
 assert.equal(e.value,'(hello\nworld');passed.push('opening punctuation and newline need no extra separator');
 e=new Editor();w=new WordWriter(e,true);for(let i=1;i<=20;i++){await w.word(i%2?'hello':'world',i);w.invalidate();}
 assert.equal(e.value,Array.from({length:20},(_,i)=>i%2?'world':'hello').join(' '));passed.push('20 consecutive glides with metadata churn');
 e=new Editor();w=new WordWriter(e,true);await w.word('hello',1);await w.literal('123');assert.equal(e.value,'hello123');assert(!w.canReplace());passed.push('literal numbers suppress pending glide separator and release correction');
 const symbols="~`[]{}|\\_=+-*/<>@#$%&()?!:;\"',.^";
 e=new Editor();w=new WordWriter(e,true);for(const glyph of symbols){await w.literal(glyph);}assert.equal(e.value,symbols);passed.push('terminal punctuation remains exact ASCII without transformations or spacing');
 await w.text('x');assert.equal(e.value,symbols+'x');passed.push('letter tap after literal punctuation has no smart separator');
 e=new Editor();w=new WordWriter(e,true);await w.literal('[]');e.pos=1;w.selection(1,1);await w.literal('{}');assert.equal(e.value,'[{}]');await w.backspace();assert.equal(e.value,'[{]');passed.push('literal insertion at moved caret and backspace preserve surrounding code');
 const result={utc:new Date().toISOString(),scope:'synthetic portable composition tests, not device acceptance',passed:passed.length,tests:passed};fs.writeFileSync(path.join(__dirname,'evidence/writer-results.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
