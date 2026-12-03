/* SPDX-License-Identifier: Apache-2.0
 * Geometry adapted from AnySoftKeyboard GestureTypingDetector.java,
 * commit45c8737c5041af7f666a765a1254af0a999e6c1e.
 * Changes: portable typed core, canonical coordinates, deterministic dictionary
 * merging, no logging, platform/Android dependencies or persistent user data.
 * See resources/rawfile/SOURCE-NOTICES.txt. This is an experimental port.
 */
export class Point {
  constructor(public x: number, public y: number) {}
}
export class Lexeme {
  constructor(public word: string, public frequency: number) {}
}
export class Candidate {
  constructor(public word: string, public score: number, public plausible: boolean = false) {}
}
class Template {
  constructor(public entry: Lexeme, public path: Point[]) {}
}
export function squared(a: Point, b: Point): number {
  return (a.x-b.x)*(a.x-b.x)+(a.y-b.y)*(a.y-b.y);
}
export function direction(ax: number, ay: number, bx: number, by: number): number {
  const size = Math.sqrt((ax*ax+ay*ay)*(bx*bx+by*by));
  return size === 0 ? 1 : 2-Math.max(-1, Math.min(1, (ax*bx+ay*by)/size));
}
export function corners(points: Point[]): Point[] {
  const clean: Point[] = [];
  for (const p of points) {
    if (Number.isFinite(p.x) && Number.isFinite(p.y) &&
      (clean.length === 0 || squared(clean[clean.length-1],p)>0)) {
      clean.push(new Point(p.x,p.y));
    }
  }
  if (clean.length <= 2) { return clean; }
  const out: Point[] = [clean[0]];
  for (let i=1;i<clean.length-1;i++) {
    const a=clean[i-1],b=clean[i],c=clean[i+1];
    const size=Math.sqrt(squared(a,b)*squared(c,b));
    const cos=((a.x-b.x)*(c.x-b.x)+(a.y-b.y)*(c.y-b.y))/size;
    if (Math.acos(Math.max(-1,Math.min(1,cos))) <= 170*Math.PI/180) { out.push(b); }
  }
  out.push(clean[clean.length-1]);
  return out;
}
// ASK's ordered-corner distance, including the direction penalty and remaining tail.
export function pathDistance(actual: Point[], expected: Point[]): number {
  if (actual.length===0 || expected.length===0 || expected.length>actual.length) { return Infinity; }
  let index=0,total=0,dx=0,dy=0,hasDirection=false;
  for (let i=0;i<actual.length;i++) {
    const p=actual[i];
    let q=expected[index], distance=Math.sqrt(squared(p,q));
    if (index+1<expected.length && Math.sqrt(squared(p,expected[index+1]))<distance) {
      q=expected[++index]; distance=Math.sqrt(squared(p,q));
    }
    let penalty=1;
    if (i>0 && index>0) {
      dx=p.x-actual[i-1].x;dy=p.y-actual[i-1].y;hasDirection=true;
      penalty=direction(dx,dy,q.x-expected[index-1].x,q.y-expected[index-1].y);
    }
    total+=distance*penalty;
  }
  const last=actual[actual.length-1];
  while(index<expected.length) {
    const q=expected[index];
    const penalty=hasDirection && index>0 ?
      direction(dx,dy,q.x-expected[index-1].x,q.y-expected[index-1].y) : 1;
    total+=Math.sqrt(squared(last,q))*penalty; index++;
  }
  return total;
}
export class Glide {
  readonly keys: Map<string,Point> = new Map<string,Point>();
  private words: Map<string,Template> = new Map<string,Template>();
  private byFirst: Map<string,Template[]> = new Map<string,Template[]>();
  constructor() {
    const rows=['qwertyuiop','asdfghjkl','zxcvbnm'];
    const starts=[50,100,200];
    for(let row=0;row<rows.length;row++) {
      for(let col=0;col<rows[row].length;col++) {
        this.keys.set(rows[row][col],new Point(starts[row]+100*col,50+130*row));
      }
    }
  }
  size(): number { return this.words.size; }
  wordPath(word: string): Point[] {
    const result: Point[]=[];
    let previous='';
    for(const c of word.toLowerCase()) {
      if(c===previous) { continue; }
      const key=this.keys.get(c);
      if(!key) { return []; }
      result.push(new Point(key.x,key.y));previous=c;
    }
    return corners(result);
  }
  loadTSV(text: string): void {
    const entries: Lexeme[]=[];
    for(const line of text.split('\n')) {
      const fields=line.split('\t');
      if(fields.length===2) { entries.push(new Lexeme(fields[0],Number(fields[1]))); }
    }
    this.merge(entries);
  }
  // Used for both public words and future private words. Rebuilds the actual swipe index.
  // No I/O here; synthetic tests only until a reviewed private importer exists.
  merge(entries: Lexeme[]): void {
    for(const entry of entries) {
      const word=entry.word.toLowerCase();
      if(!/^[a-z]{1,32}$/.test(word) || !Number.isFinite(entry.frequency)) { continue; }
      const old=this.words.get(word);
      const frequency=Math.max(old?.entry.frequency ?? 0,Math.max(0,Math.min(255,entry.frequency)));
      this.words.set(word,new Template(new Lexeme(word,frequency),this.wordPath(word)));
    }
    this.byFirst.clear();
    this.words.forEach((template: Template) => {
      const first=template.entry.word[0];
      let group=this.byFirst.get(first);
      if(!group) { group=[];this.byFirst.set(first,group); }
      group.push(template);
    });
  }
  recognize(points: Point[], limit: number=5): Candidate[] {
    if(points.length<2 || points.length>1024) { return []; }
    const path=corners(points);
    if(path.length<2) { return []; }
    const start=path[0], end=path[path.length-1],result: Candidate[]=[];
    this.byFirst.forEach((templates: Template[], letter: string) => {
      const key=this.keys.get(letter);
      if(!key) { return; }
      const startDistance=squared(start,key);
      if(startDistance>22500) { return; }
      const inside=Math.abs(start.x-key.x)<=50 && Math.abs(start.y-key.y)<=65;
      for(const template of templates) {
        const last=template.path[template.path.length-1];
        const endDistance=squared(end,last);
        if(endDistance>562500) { continue; }
        const fit=pathDistance(path,template.path);
        const score=fit-2.5*template.entry.frequency+
          (inside ? 0 : startDistance*0.000667)+endDistance*0.000333;
        if(Number.isFinite(score)) { result.push(new Candidate(template.entry.word,score,
          startDistance <= 15625 && endDistance <= 15625 && fit / path.length <= 100)); }
      }
    });
    result.sort((a: Candidate,b: Candidate) => a.score-b.score || a.word.localeCompare(b.word));
    return result.slice(0,Math.max(1,Math.min(limit,10)));
  }
}
