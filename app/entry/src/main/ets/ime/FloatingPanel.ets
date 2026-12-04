// SPDX-License-Identifier: Apache-2.0
import { inputMethodEngine } from '@kit.IMEKit';
import { display } from '@kit.ArkUI';
import { clampPanel } from '../core/PanelGeometry';
import { PanelPolicy,PanelSize,HardwareState,nextPanelSize,panelDimensions } from '../core/PanelPolicy';
import { HardwareKeyboard } from './HardwareKeyboard';

export class FloatingPanel {
  static current: FloatingPanel | undefined=undefined;
  private panel: inputMethodEngine.Panel;
  private policy: PanelPolicy=new PanelPolicy();
  private hardware: HardwareKeyboard;
  private x: number=0;
  private y: number=0;
  private expandedX: number=0;
  private expandedY: number=0;
  private width: number=0;
  private height: number=0;
  private density: number=1;
  private laidOutSize: PanelSize=PanelSize.Sliver;
  private dragging: boolean=false;
  private alive: boolean=true;
  private changing: boolean=false;
  private modeChanging: boolean=false;
  private docked: boolean=false;
  private ready: boolean=false;
  private shown: boolean=false;
  private queue: Promise<void>=Promise.resolve();
  private canShow: ()=>boolean;
  private validateEditor: ()=>Promise<boolean>;
  private displayChange: (id: number)=>void=(_id: number)=>{ this.enqueue(async()=>{ await this.layout(false); }); };

  constructor(panel: inputMethodEngine.Panel,canShow: ()=>boolean,validateEditor: ()=>Promise<boolean>) {
    this.panel=panel;this.canShow=canShow;this.validateEditor=validateEditor;FloatingPanel.current=this;
    AppStorage.setOrCreate('panelDocked',false);
    AppStorage.setOrCreate('panelCompact',false);
    AppStorage.setOrCreate('panelSliver',true);
    AppStorage.setOrCreate('panelDragging',false);
    this.hardware=new HardwareKeyboard((state: HardwareState)=>{
      this.policy.hardwareChanged(state);
      if(this.ready) { this.enqueue(async()=>{ await this.syncVisibility(); }); }
    });
    display.on('change',this.displayChange);
  }
  private enqueue(action: ()=>Promise<void>): Promise<void> {
    this.queue=this.queue.then(async()=>{
      if(!this.alive) { return; }
      this.changing=true;this.cancel();
      try { await action(); }
      catch { AppStorage.setOrCreate('imeStatus','Keyboard panel change unavailable'); }
      finally { this.changing=false;this.modeChanging=false; }
    });
    return this.queue;
  }
  async initialize(): Promise<void> {
    await this.hardware.refresh();this.policy.autoShow();
    await this.layout(true);this.ready=true;
  }
  editorStarted(): void {
    this.policy.editorStarted();
    // inputStart binds an editor; it is not a visibility command. Hiding here
    // makes Huawei Notes detach the newly focused editor before keyboardShow.
    // Framework hide/stop, hardware handover and manual Close own dismissal.
  }
  editorStopped(): void {
    this.policy.editorStopped();this.cancel();
    this.enqueue(async()=>{ await this.hidePanel(); });
  }
  otherKeyboard(present: boolean): void {
    this.policy.otherKeyboard(present);
    this.enqueue(async()=>{ await this.syncVisibility(); });
  }
  systemHidden(): void { this.policy.systemHidden();this.enqueue(async()=>{ await this.hidePanel(); }); }
  showRequested(): void { this.policy.showRequested(); }
  close(): Promise<void> {
    this.policy.close();this.cancel();
    return this.enqueue(async()=>{ await this.hidePanel(); });
  }
  private async hidePanel(): Promise<void> {
    // A redundant native hide can acknowledge after a newer keyboardShow and
    // cancel it (observed in Huawei Notes). Never hide a panel we have not shown.
    if(!this.shown) { return; }
    await this.panel.hide();this.shown=false;
  }
  private allowed(): boolean { return this.alive && this.canShow() && this.policy.shouldShow(); }
  private async present(): Promise<void> {
    if(!this.allowed() || !await this.validateEditor() || !this.allowed()) {
      await this.hidePanel();return;
    }
    await this.panel.show();this.shown=true;
  }
  private async syncVisibility(): Promise<void> {
    if(!this.allowed()) { await this.hidePanel();return; }
    await this.applyMode();
    if(this.allowed()) { await this.present(); }
  }
  async show(): Promise<void> {
    // Do not show a full keyboard for a frame while device enumeration is pending.
    await this.hardware.refresh();
    await this.enqueue(async()=>{
      await this.syncVisibility();
    });
  }
  private async applyMode(): Promise<void> {
    let flagChanged=false;
    if(this.policy.size===PanelSize.Sliver && this.docked) {
      this.modeChanging=true;
      await this.hidePanel();this.panel.changeFlag(inputMethodEngine.PanelFlag.FLG_FLOATING);
      this.docked=false;flagChanged=true;
    }
    await this.layout(false);
    if(flagChanged && this.allowed()) { await this.present(); }
  }
  private async layout(initial: boolean): Promise<void> {
    const screen=display.getDefaultDisplaySync();this.density=screen.densityPixels;
    const size=this.policy.size,dimensions=panelDimensions(size);
    this.width=this.docked ? screen.width : Math.floor(Math.min(dimensions[0]*this.density,screen.width-32*this.density));
    this.height=Math.floor(Math.min(dimensions[1]*this.density,screen.height-128*this.density));
    if(initial) {
      this.expandedX=(screen.width-920*this.density)/2;
      this.expandedY=screen.height-408*this.density-88*this.density;
      this.x=this.expandedX;this.y=this.expandedY;
    }
    if(size===PanelSize.Sliver && (initial || this.laidOutSize!==PanelSize.Sliver)) {
      if(!initial) { this.expandedX=this.x;this.expandedY=this.y; }
      this.x=screen.width-this.width-16*this.density;
      this.y=screen.height-this.height-80*this.density;
    } else if(size!==PanelSize.Sliver && this.laidOutSize===PanelSize.Sliver) {
      this.x=this.expandedX;this.y=this.expandedY;
    }
    AppStorage.setOrCreate('panelCompact',size===PanelSize.Compact);
    AppStorage.setOrCreate('panelSliver',size===PanelSize.Sliver);
    AppStorage.setOrCreate('panelDocked',this.docked);
    await this.panel.resize(this.width,this.height);
    if(!this.docked) {
      const pos=clampPanel(this.x,this.y,this.width,this.height,screen.width,screen.height-64*this.density,16*this.density);
      this.x=pos.x;this.y=pos.y;await this.panel.moveTo(this.x,this.y);
    }
    this.laidOutSize=size;
  }
  begin(displayX: number,displayY: number,windowX: number,windowY: number): void {
    if(!this.alive || this.docked || this.changing) { return; }
    this.x=Math.round((displayX-windowX)*this.density);this.y=Math.round((displayY-windowY)*this.density);
    try { this.panel.startMoving();this.dragging=true;AppStorage.setOrCreate('panelDragging',true); }
    catch { AppStorage.setOrCreate('imeStatus','Native panel dragging unavailable'); }
  }
  move(displayX: number,displayY: number,windowX: number,windowY: number): void {
    if(!this.dragging || !this.alive) { return; }
    this.x=Math.round((displayX-windowX)*this.density);this.y=Math.round((displayY-windowY)*this.density);
  }
  end(): void { this.dragging=false;AppStorage.setOrCreate('panelDragging',false); }
  cancel(): void { this.end(); }
  setSize(size: PanelSize): Promise<void> {
    return this.enqueue(async()=>{ this.policy.select(size);await this.applyMode(); });
  }
  cycle(): Promise<void> {
    return this.enqueue(async()=>{ this.policy.select(nextPanelSize(this.policy.size));await this.applyMode(); });
  }
  isChangingMode(): boolean { return this.modeChanging; }
  toggle(): Promise<void> {
    return this.enqueue(async()=>{
      this.modeChanging=true;
      await this.hidePanel();this.docked=!this.docked;
      this.panel.changeFlag(this.docked ? inputMethodEngine.PanelFlag.FLG_FIXED : inputMethodEngine.PanelFlag.FLG_FLOATING);
      await this.layout(false);
      if(this.allowed()) { await this.present(); }
    });
  }
  dispose(): void {
    this.alive=false;this.cancel();this.hardware.dispose();display.off('change',this.displayChange);
    if(FloatingPanel.current===this) { FloatingPanel.current=undefined; }
  }
}
