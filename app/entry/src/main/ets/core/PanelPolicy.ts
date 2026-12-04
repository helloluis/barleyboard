// SPDX-License-Identifier: Apache-2.0
export enum PanelSize { Large=0, Compact=1, Sliver=2 }
export enum HardwareState { Unknown=0, Absent=1, Present=2 }
export function nextPanelSize(size: PanelSize): PanelSize { return (size+1)%3; }
export function panelDimensions(size: PanelSize): number[] {
  return size===PanelSize.Large ? [920,408] : size===PanelSize.Compact ? [600,300] : [72,44];
}
export class PanelPolicy {
  size: PanelSize=PanelSize.Sliver;
  hardware: HardwareState=HardwareState.Unknown;
  private preferred: PanelSize=PanelSize.Large;
  private explicit: boolean=false;
  select(size: PanelSize): void { this.size=size;this.preferred=size;this.explicit=true; }
  editorStarted(): void { this.explicit=false;this.autoShow(); }
  autoShow(): void {
    if(!this.explicit) { this.size=this.hardware===HardwareState.Absent ? this.preferred : PanelSize.Sliver; }
  }
  hardwareChanged(state: HardwareState): void {
    if(state===this.hardware) { return; }
    this.hardware=state;this.explicit=false;this.autoShow();
  }
}
