// SPDX-License-Identifier: Apache-2.0
import { inputMethodEngine } from '@kit.IMEKit';
import { display } from '@kit.ArkUI';
import { clampPanel } from '../core/PanelGeometry';

// Owns only the native IME panel. No overlay, focus request, editor reads or logging.
export class FloatingPanel {
  static current: FloatingPanel | undefined = undefined;
  private panel: inputMethodEngine.Panel;
  private x: number = 0;
  private y: number = 0;
  private width: number = 0;
  private height: number = 0;
  private density: number = 1;
  private dragging: boolean = false;
  private alive: boolean = true;
  private changing: boolean = false;
  private docked: boolean = false;
  private compact: boolean = false;
  private displayChange: (id: number) => void = (_id: number) => { this.reflow(); };

  constructor(panel: inputMethodEngine.Panel) {
    this.panel = panel;
    FloatingPanel.current = this;
    AppStorage.setOrCreate('panelDocked', false);
    AppStorage.setOrCreate('panelCompact', false);
    AppStorage.setOrCreate('panelDragging', false);
    display.on('change', this.displayChange);
  }

  async initialize(): Promise<void> { await this.layout(true); }

  private async layout(initial: boolean): Promise<void> {
    const screen = display.getDefaultDisplaySync();
    this.density = screen.densityPixels;
    this.width = this.docked ? screen.width : Math.floor(Math.min((this.compact ? 600 : 920)*this.density, screen.width-32*this.density));
    this.height = Math.floor(Math.min((this.compact ? 300 : 408)*this.density, screen.height-128*this.density));
    await this.panel.resize(this.width, this.height);
    if (initial) {
      this.x = (screen.width-this.width)/2;
      this.y = screen.height-this.height-88*this.density;
    }
    if (!this.docked) {
      const pos = clampPanel(this.x,this.y,this.width,this.height,screen.width,
        screen.height-64*this.density,16*this.density);
      this.x=pos.x;this.y=pos.y;
      await this.panel.moveTo(this.x,this.y);
    }
  }

  private async reflow(): Promise<void> {
    if (!this.alive || this.changing) { return; }
    this.cancel();
    try { await this.layout(false); }
    catch { AppStorage.setOrCreate('imeStatus','Panel resize unavailable'); }
  }

  begin(displayX: number,displayY: number,windowX: number,windowY: number): void {
    if (!this.alive || this.docked || this.changing) { return; }
    // Observe our own panel's origin from this input event. No editor text access.
    this.x=Math.round((displayX-windowX)*this.density);
    this.y=Math.round((displayY-windowY)*this.density);
    try {
      // OpenHarmony6/HarmonyOS public API supports floating soft-keyboard windows.
      // Let WindowManager own pointer capture/movement instead of racing moveTo calls.
      this.panel.startMoving();
      this.dragging=true;AppStorage.setOrCreate('panelDragging',true);
    } catch { AppStorage.setOrCreate('imeStatus','Native panel dragging unavailable'); }
  }

  move(displayX: number,displayY: number,windowX: number,windowY: number): void {
    if (!this.dragging || !this.alive) { return; }
    this.x=Math.round((displayX-windowX)*this.density);
    this.y=Math.round((displayY-windowY)*this.density);
  }
  end(): void { this.dragging=false;AppStorage.setOrCreate('panelDragging',false); }
  cancel(): void { this.end(); }

  async setCompact(compact: boolean): Promise<void> {
    if (!this.alive || this.changing) { return; }
    this.cancel();this.changing=true;
    try {
      this.compact=compact;AppStorage.setOrCreate('panelCompact',compact);
      await this.layout(false);
    } catch { AppStorage.setOrCreate('imeStatus','Panel size change failed'); }
    finally { this.changing=false; }
  }

  isChangingMode(): boolean { return this.changing; }

  async toggle(): Promise<void> {
    if (!this.alive || this.changing) { return; }
    this.cancel();this.changing=true;
    try {
      await this.panel.hide();
      this.docked=!this.docked;
      this.panel.changeFlag(this.docked ? inputMethodEngine.PanelFlag.FLG_FIXED : inputMethodEngine.PanelFlag.FLG_FLOATING);
      await this.layout(false);
      AppStorage.setOrCreate('panelDocked',this.docked);
      await this.panel.show();
    } catch { AppStorage.setOrCreate('imeStatus','Panel mode change failed'); }
    finally { this.changing=false; }
  }

  dispose(): void {
    this.cancel();this.alive=false;
    display.off('change',this.displayChange);
    if(FloatingPanel.current===this) { FloatingPanel.current=undefined; }
  }
}
