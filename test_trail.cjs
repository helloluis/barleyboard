// Visual timing uses explicit synthetic clocks; no device or real typing.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
const file=path.join(__dirname,'app/entry/src/main/ets/core/GlideTrail.ts');const m={exports:{}};
new Function('module','exports',ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2020}}).outputText)(m,m.exports);
const {GlideTrail}=m.exports;const tests=[];const trail=new GlideTrail();
trail.add(0,0,0);trail.add(100,0,50);assert.equal(trail.segments(50)[0].alpha,1);tests.push('fresh segment full layer alpha, capped by 26% component opacity');
const alpha=trail.segments(150)[0].alpha;assert(alpha>0&&alpha<.5);tests.push('older segment fades by timestamp');
trail.add(200,10,150);const s=trail.segments(150);assert(s[0].alpha<s[1].alpha);tests.push('tail is dimmer than finger head');
assert.equal(trail.segments(431).length,0);tests.push('stationary tail expires within 280ms');
trail.add(0,0,500);trail.add(20,0,510);trail.clear();assert.equal(trail.segments(511).length,0);tests.push('lift/cancel clear immediately');
for(let i=0;i<2000;i++)trail.add(i,0,1000);assert.equal(trail.segments(1000).length,127);tests.push('visual sample count bounded independently of gesture length');
const full=[];trail.clear();for(let i=0;i<100;i++){full.push({x:i,y:i});trail.add(full[i].x,full[i].y,i*10);}trail.segments(1300);assert.equal(full.length,100);assert.deepEqual(full[0],{x:0,y:0});tests.push('visual expiry cannot discard recognition points');
trail.clear();trail.add(NaN,0,1);trail.add(0,0,Infinity);assert.equal(trail.segments(1).length,0);tests.push('nonfinite visual samples rejected');
const report={scope:'Mac visual model tests; physical smoothness untested',passed:tests.length,tests};fs.writeFileSync(path.join(__dirname,'evidence/trail-results.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report));
