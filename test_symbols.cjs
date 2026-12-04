// Layout coverage and literal glyph identity, not device acceptance.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const ts=require('/Applications/DevEco-Studio.app/Contents/tools/hvigor/hvigor/node_modules/typescript');
const file=path.join(__dirname,'app/entry/src/main/ets/core/Symbols.ts');
const m={exports:{}};new Function('exports',ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{module:ts.ModuleKind.CommonJS}}).outputText)(m.exports);
const {SYMBOL_PAGES,symbolAt}=m.exports;
for(let p=0;p<2;p++) {
 assert.equal(SYMBOL_PAGES[p].length,26,'full existing 26-key layout');
 for(const [i,c] of [...'qwertyuiopasdfghjklzxcvbnm'].entries())assert.equal(symbolAt(c,p),SYMBOL_PAGES[p][i]);
}
for(let c=33;c<=126;c++)if(!/[a-zA-Z]/.test(String.fromCharCode(c)))assert(SYMBOL_PAGES.join('').includes(String.fromCharCode(c)),'missing ASCII '+c);
for(const c of '~`[]{}|')assert(SYMBOL_PAGES[0].includes(c),'requested terminal glyph on first page');
assert.equal(symbolAt('?',0),'');
console.log('PASS: both 26-key pages; every ASCII digit/punctuation; terminal glyphs on page one; invalid lookup safe');
