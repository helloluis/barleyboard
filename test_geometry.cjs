// Synthetic bounds tests; no device access.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),cp=require('node:child_process');
const out=path.join(__dirname,'evidence/geometry');fs.mkdirSync(out,{recursive:true});
const tsc=path.join(process.env.DEVECO_HOME || '/Applications/DevEco-Studio.app/Contents','tools/hvigor/hvigor/node_modules/typescript/lib/tsc.js');
cp.execFileSync(process.execPath,[tsc,path.join(__dirname,'app/entry/src/main/ets/core/PanelGeometry.ts'),'--target','es2020','--module','commonjs','--strict','--outDir',out]);
const {clampPanel}=require(path.join(out,'PanelGeometry.js'));
let n=0;
for(const [sw,sh,w,h,m] of [[3240,2032,1840,816,32],[2160,3112,1840,816,32],[980,852,900,600,16]]) {
 for(const [x,y] of [[-10000,-10000],[100000,100000],[0,0],[sw/2,sh/2]]) {
  const p=clampPanel(x,y,w,h,sw,sh,m);assert(p.x>=m&&p.y>=m);assert(p.x+w<=sw-m&&p.y+h<=sh-m);n++;
 }
}
const tiny=clampPanel(999,999,100,100,80,80,16);assert.equal(tiny.x,0);assert.equal(tiny.y,0);
console.log(JSON.stringify({scope:'portable bounds only; not physical drag or focus',passed:n+1}));
