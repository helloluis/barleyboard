// SPDX-License-Identifier: Apache-2.0
// Visual samples only. The recognizer retains its separate complete gesture.
export class TrailPoint {
  constructor(public x: number, public y: number, public time: number) {}
}
export class TrailSegment {
  constructor(public from: TrailPoint, public to: TrailPoint, public alpha: number) {}
}
export class GlideTrail {
  static readonly lifetime: number = 280;
  private samples: TrailPoint[] = [];
  add(x: number, y: number, now: number): void {
    if(!Number.isFinite(x) || !Number.isFinite(y) || !Number.isFinite(now)) { return; }
    this.samples.push(new TrailPoint(x,y,now));
    this.prune(now);
    if(this.samples.length>128) { this.samples.splice(0,this.samples.length-128); }
  }
  clear(): void { this.samples=[]; }
  private prune(now: number): void {
    this.samples=this.samples.filter((point: TrailPoint)=>now-point.time<GlideTrail.lifetime);
  }
  segments(now: number): TrailSegment[] {
    this.prune(now);
    const result: TrailSegment[]=[];
    for(let i=1;i<this.samples.length;i++) {
      const age=Math.max(0,now-this.samples[i].time);
      const fade=1-age/GlideTrail.lifetime;
      result.push(new TrailSegment(this.samples[i-1],this.samples[i],fade*fade));
    }
    return result;
  }
}
