// SPDX-License-Identifier: Apache-2.0
export enum PanelSize { Large=0, Compact=1, Sliver=2 }
export enum HardwareState { Unknown=0, Absent=1, Present=2 }
export function nextPanelSize(size: PanelSize): PanelSize { return (size+1)%3; }
export function panelDimensions(size: PanelSize): number[] {
  return size===PanelSize.Large ? [920,408] : size===PanelSize.Compact ? [600,300] : [72,44];
}
export class PanelPolicy {
  size: PanelSize=PanelSize.Large;
  hardware: HardwareState=HardwareState.Unknown;
  private dismissed: boolean=false;
  private hideAcknowledged: boolean=false;
  private otherIme: boolean=false;
  private active: boolean=false;
  select(size: PanelSize): void { this.size=size; }
  editorStarted(): void { this.active=true; }
  editorStopped(): void { this.active=false; this.dismissed=false; this.hideAcknowledged=false; }
  close(): void { this.dismissed=true;this.hideAcknowledged=false; }
  systemHidden(): void { if(this.dismissed) { this.hideAcknowledged=true; } }
  showRequested(): void {
    if(this.dismissed && this.hideAcknowledged) { this.dismissed=false;this.hideAcknowledged=false; }
  }
  otherKeyboard(present: boolean): void { this.otherIme=present; }
  mustYieldScreen(): boolean {
    return this.dismissed || this.otherIme || this.hardware!==HardwareState.Absent;
  }
  shouldShow(): boolean {
    return this.active && !this.mustYieldScreen();
  }
  autoShow(): void {} // Visibility never changes the user's manual size.
  hardwareChanged(state: HardwareState): void { this.hardware=state; }
}
