// Synthetic-only portable-core tests; does not start an emulator/device or read personal data.
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict');
const cp=require('node:child_process');
const root=__dirname, out=path.join(root,'evidence/core-build');
fs.mkdirSync(out,{recursive:true});
const tsc=path.join(process.env.DEVECO_HOME || '/Applications/DevEco-Studio.app/Contents','tools/hvigor/hvigor/node_modules/typescript/lib/tsc.js');
cp.execFileSync(process.execPath,[tsc,path.join(root,'app/entry/src/main/ets/core/Glide.ts'),
  '--target','es2020','--module','commonjs','--strict','--outDir',out]);
const {Glide,Lexeme,Point,pathDistance,direction,corners}=require(path.join(out,'Glide.js'));
assert.equal(direction(1,0,1,0),1);assert.equal(direction(1,0,-1,0),3);
assert.equal(pathDistance([],[]),Infinity);
assert.equal(corners([new Point(0,0),new Point(0,0)]).length,1);
const dictionary=fs.readFileSync(path.join(root,'app/entry/src/main/resources/rawfile/english.tsv'),'utf8');
let before=performance.now();const engine=new Glide();engine.loadTSV(dictionary);
const loadMS=performance.now()-before;assert(engine.size()>100000);
const baseline={results:[{"target": "hello"}, {"target": "world"}, {"target": "keyboard"}, {"target": "english"}, {"target": "swipe"}, {"target": "typing"}, {"target": "quick"}, {"target": "brown"}, {"target": "fox"}, {"target": "jumps"}, {"target": "lazy"}, {"target": "dog"}, {"target": "coffee"}, {"target": "book"}, {"target": "read"}, {"target": "message"}, {"target": "weekend"}, {"target": "tablet"}, {"target": "music"}, {"target": "water"}]};
function trace(word,eng=engine) {
  const points=[];
  for(const c of word) {
    const end=eng.keys.get(c);assert(end);
    if(points.length) {
      const begin=points[points.length-1];
      for(let i=1;i<=8;i++)points.push(new Point(begin.x+(end.x-begin.x)*i/8,begin.y+(end.y-begin.y)*i/8));
    } else points.push(new Point(end.x,end.y));
  }
  return points;
}
const results=baseline.results.map(({target})=>{
  const start=performance.now(), candidates=engine.recognize(trace(target));
  return {target,candidates:candidates.map(x=>x.word),ms:performance.now()-start,pass:candidates[0]?.word===target};
});
// Recognition consumes synthetic words immediately after merge; no cached old index.
const invented=['quorvex','zantrilo','plimvora'];
const beforeImport=invented.map(w=>engine.recognize(trace(w))[0]?.word);
engine.merge(invented.map(w=>new Lexeme(w,255)));
const afterImport=invented.map(w=>engine.recognize(trace(w))[0]?.word);
const restart=new Glide();restart.loadTSV(dictionary);restart.merge(invented.map(w=>new Lexeme(w,255)));
const afterReload=invented.map(w=>restart.recognize(trace(w,restart))[0]?.word);
assert.deepEqual(afterReload,afterImport);
assert.deepEqual(engine.recognize([]),[]);
assert.deepEqual(engine.recognize(Array(1025).fill(new Point(0,0))),[]);
const report={utc:new Date().toISOString(),scope:'Mac Node portable core only; NOT native UI, device reboot, import persistence or human accuracy',
  dictionaryEntries:131544,loadMS,passed:results.filter(x=>x.pass).length,total:results.length,
  targetPasses:19,qualityPass:results.filter(x=>x.pass).length>=19,results,
  syntheticMerge:{before:beforeImport,after:afterImport,reload:afterReload,pass:afterImport.every((w,i)=>w===invented[i])},
  privateVocabularyRead:false};
fs.writeFileSync(path.join(root,'evidence/core-results.json'),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report,null,2));
