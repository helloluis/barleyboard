// SPDX-License-Identifier: Apache-2.0
// Classifies only grip gestures; no key paths, editor text, or platform dependencies.
export enum GripAction { None=0, StartDrag=1, Cycle=2 }
export class GripGesture {
  private pointer: number=-1;
  private x: number=0;
  private y: number=0;
  private started: number=0;
  private moving: boolean=false;
  private lastTap: number=-1000;
  private lastX: number=0;
  private lastY: number=0;
  down(id: number,x: number,y: number,now: number): void {
    this.pointer=id;this.x=x;this.y=y;this.started=now;this.moving=false;
  }
  move(id: number,x: number,y: number): GripAction {
    if(id!==this.pointer || this.moving) { return GripAction.None; }
    if((x-this.x)*(x-this.x)+(y-this.y)*(y-this.y)>=64) {
      this.moving=true;this.lastTap=-1000;return GripAction.StartDrag;
    }
    return GripAction.None;
  }
  up(id: number,x: number,y: number,now: number): GripAction {
    if(id!==this.pointer) { return GripAction.None; }
    const tap=!this.moving && now-this.started<=350 &&
      (x-this.x)*(x-this.x)+(y-this.y)*(y-this.y)<64;
    this.pointer=-1;this.moving=false;
    if(!tap) { this.lastTap=-1000;return GripAction.None; }
    if(now-this.lastTap<=350 && now>=this.lastTap &&
      (x-this.lastX)*(x-this.lastX)+(y-this.lastY)*(y-this.lastY)<=576) {
      this.lastTap=-1000;return GripAction.Cycle;
    }
    this.lastTap=now;this.lastX=x;this.lastY=y;return GripAction.None;
  }
  cancel(): void { this.pointer=-1;this.moving=false;this.lastTap=-1000; }
}
