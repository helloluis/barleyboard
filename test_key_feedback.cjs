// Exercise the actual Keyboard touch/clear methods; rendering/native input remain device tests.
const fs=require('fs'),assert=require('node:assert/strict'),ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
const source=fs.readFileSync('app/entry/src/main/ets/pages/Keyboard.ets','utf8');
function method(name){const a=source.indexOf('  private '+name+'(');assert(a>=0);let b=source.indexOf('{',a),depth=1,end=b+1;for(;depth&&end<source.length;end++){if(source[end]==='{')depth++;if(source[end]==='}')depth--;}return source.slice(a,end);}
const names=['clear','touch','keyAt','pressAction','toggleShift'];
const code=ts.transpileModule('class K {'+names.map(method).join('\n')+'};module.exports=K',{compilerOptions:{target:ts.ScriptTarget.ES2020}}).outputText;
let clicks=0,insertions=[],recognitionPoints=0;const Session={generation:1,insert:x=>insertions.push(x),literal:x=>insertions.push(x),word:x=>insertions.push(x),backspace:()=>insertions.push('<backspace>')};
class Point{constructor(x,y){this.x=x;this.y=y;}}
const squared=(a,b)=>(a.x-b.x)**2+(a.y-b.y)**2;
const Lexicon={ready:true,engine:{keys:new Map([['t',new Point(450,50)],['o',new Point(850,50)]]),recognize:p=>{recognitionPoints=p.length;return [{word:'to',plausible:true}]}}};
const TouchType={Down:0,Move:1,Up:2,Cancel:3};const m={exports:{}};
new Function('module','Session','KeySound','Point','squared','Lexicon','TouchType','symbolAt',code)(m,Session,{click:()=>clicks++},Point,squared,Lexicon,TouchType,()=> '|');
const k=new m.exports();Object.assign(k,{attached:true,dragging:false,canvas:{width:1000,height:390},points:[],choices:[],pressedKey:'',symbols:false,shifted:false,glideAllowed:true,paint:()=>{},clearTrail:()=>{},trail:{add:()=>{}},paintTrail:()=>{}});
function event(type,x=450,y=50,count=1,id=1){k.touch({type,touches:Array(count).fill({id}),changedTouches:[{id,x,y}]});}
const tests=[];event(0);assert.equal(k.pressedKey,'t');assert.equal(clicks,0);event(2);assert.equal(k.pressedKey,'');assert.deepEqual(insertions,['t']);assert.equal(clicks,1);tests.push('down highlights immediately; lift clears and inserts/clicks once');
event(0);event(3);assert.equal(k.pressedKey,'');assert.equal(clicks,1);tests.push('cancel clears without text/sound');
event(0);event(1,450,50,2);assert.equal(k.pressedKey,'');event(2);assert.equal(clicks,1);tests.push('multitouch cancels without delayed commit');
event(0);event(1,650);assert.equal(k.pressedKey,'');event(1,750);assert.equal(clicks,1);event(2,850);assert.equal(clicks,2);assert.equal(insertions.at(-1),'to');assert.equal(recognitionPoints,4);tests.push('glide keeps full samples, no crossing clicks, one word/finish click');
event(0);k.clear();event(2);assert.equal(k.pressedKey,'');assert.equal(clicks,2);tests.push('editor/size clear cancels pending feedback and commit');
k.symbols=true;event(0);event(2);assert.equal(insertions.at(-1),'|');assert.equal(clicks,3);tests.push('literal symbols retain one click and unmodified insertion');
k.pressAction({type:0,touches:[{}]},'shift');assert.equal(k.pressedKey,'shift');k.pressAction({type:3,touches:[]},'shift');assert.equal(k.pressedKey,'');tests.push('semantic Shift/Backspace overlay cancels pressed state');
const report={scope:'Actual gesture controller methods with synthetic platform/recognizer; NOT visual/human audio evidence',passed:tests.length,tests};fs.writeFileSync('evidence/key-feedback-results.json',JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report));
