// SPDX-License-Identifier: Apache-2.0
import { inputMethodEngine } from '@kit.IMEKit';
import { display, window } from '@kit.ArkUI';
import { clampPanel, PanelPosition } from '../core/PanelGeometry';
import { PanelPolicy,PanelSize,HardwareState,nextPanelSize,panelDimensions } from '../core/PanelPolicy';
import { PanelPreference,PanelPreferenceStore } from '../core/PanelPreference';
import { HardwareKeyboard } from './HardwareKeyboard';

export class FloatingPanel {
  static current: FloatingPanel | undefined=undefined;
  private panel: inputMethodEngine.Panel;
  private policy: PanelPolicy=new PanelPolicy();
  private hardware: HardwareKeyboard;
  private x: number=0;
  private y: number=0;
  private positions: Map<PanelSize, PanelPosition>=new Map();
  private nativeWindow: window.Window | undefined=undefined;
  private rectChanged: (event: window.RectChangeOptions)=>void=(event: window.RectChangeOptions)=>{
    // Native startMoving owns the gesture after capture; final touch callbacks
    // are not guaranteed. Window coordinates (px), not touch deltas, are truth.
    if(this.changing || !this.shown || this.docked) { return; }
    this.rememberRect(event.rect);
    if(event.reason===window.RectChangeReason.DRAG_END) { this.end(); }
  };
  private width: number=0;
  private height: number=0;
  private density: number=1;
  private laidOutSize: PanelSize=PanelSize.Sliver;
  private dragging: boolean=false;
  private alive: boolean=true;
  private changing: boolean=false;
  private modeChanging: boolean=false;
  private docked: boolean=false;
  private preferredDocked: boolean=false;
  private preferenceStore: PanelPreferenceStore | undefined=undefined;
  private ready: boolean=false;
  private shown: boolean=false;
  private visibilityRevision: number=0;
  private panelShown: ()=>void=()=>{
    if(!this.alive) { return; }
    this.visibilityRevision++;this.shown=true;
    // The framework can show a SOFT_KEYBOARD without calling our present().
    // Track actual native visibility; a repeated field tap must not bypass yield.
    // Do not manufacture editor focus/show permission or touch another IME.
    if(this.policy.mustYieldScreen()) {
      this.enqueue(async()=>{ if(this.policy.mustYieldScreen()) { await this.hidePanel(); } });
    }
  };
  private panelHidden: ()=>void=()=>{
    if(!this.alive) { return; }
    this.visibilityRevision++;this.shown=false;this.cancel();
  };
  private queue: Promise<void>=Promise.resolve();
  private canShow: ()=>boolean;
  private validateEditor: ()=>Promise<boolean>;
  private displayChange: (id: number)=>void=(_id: number)=>{ this.enqueue(async()=>{ await this.layout(false); }); };

  constructor(panel: inputMethodEngine.Panel,canShow: ()=>boolean,validateEditor: ()=>Promise<boolean>,preferenceStore?: PanelPreferenceStore) {
    this.preferenceStore=preferenceStore;
    const saved=preferenceStore?.read() ?? new PanelPreference();
    this.policy.select(saved.size);this.preferredDocked=saved.docked;
    this.panel=panel;this.canShow=canShow;this.validateEditor=validateEditor;FloatingPanel.current=this;
    this.panel.on('show',this.panelShown);this.panel.on('hide',this.panelHidden);
    AppStorage.setOrCreate('panelDocked',false);
    AppStorage.setOrCreate('panelCompact',this.policy.size===PanelSize.Compact);
    AppStorage.setOrCreate('panelSliver',this.policy.size===PanelSize.Sliver);
    AppStorage.setOrCreate('panelDragging',false);
    this.hardware=new HardwareKeyboard((state: HardwareState)=>{
      this.policy.hardwareChanged(state);
      if(this.ready) { this.enqueue(async()=>{ await this.syncVisibility(); }); }
    });
    display.on('change',this.displayChange);
  }
  observeWindow(name: string | undefined): void {
    if(!name || this.nativeWindow || !this.alive) { return; }
    try {
      const own=window.findWindow(name);
      own.on('windowRectChange',this.rectChanged);this.nativeWindow=own;
      this.capturePosition();
    } catch { AppStorage.setOrCreate('imeStatus','Keyboard position tracking unavailable'); }
  }
  private rememberRect(rect: window.Rect): void {
    if(!this.alive || this.docked || rect.width!==this.width || rect.height!==this.height) { return; }
    if(!Number.isFinite(rect.left) || !Number.isFinite(rect.top)) { return; }
    if(rect.left===this.x && rect.top===this.y) { return; }
    this.x=rect.left;this.y=rect.top;
    this.positions.set(this.laidOutSize,new PanelPosition(this.x,this.y));
  }
  private capturePosition(): void {
    if(!this.shown || this.docked || !this.nativeWindow) { return; }
    try { this.rememberRect(this.nativeWindow.getWindowProperties().windowRect); } catch {}
  }
  private enqueue(action: ()=>Promise<void>): Promise<void> {
    this.queue=this.queue.then(async()=>{
      if(!this.alive) { return; }
      this.capturePosition();this.changing=true;this.cancel();
      try { await action(); }
      catch { AppStorage.setOrCreate('imeStatus','Keyboard panel change unavailable'); }
      finally { this.changing=false;this.modeChanging=false; }
    });
    return this.queue;
  }
  async initialize(): Promise<void> {
    await this.hardware.refresh();this.policy.autoShow();
    // Restore size/flag before UI content is attached or present() can run.
    this.docked=this.preferredDocked && this.policy.size!==PanelSize.Sliver;
    if(this.docked) { this.panel.changeFlag(inputMethodEngine.PanelFlag.FLG_FIXED); }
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
    // Avoid redundant hides (Notes focus regression), but count framework-owned
    // visibility too. Panel show/hide events, not only our calls, are authority.
    if(!this.shown) { return; }
    this.capturePosition();const revision=this.visibilityRevision;
    await this.panel.hide();
    if(revision===this.visibilityRevision) { this.shown=false; }
  }
  private allowed(): boolean { return this.alive && this.ready && this.canShow() && this.policy.shouldShow(); }
  private async present(): Promise<void> {
    if(!this.allowed() || !await this.validateEditor() || !this.allowed()) {
      await this.hidePanel();return;
    }
    const revision=this.visibilityRevision;
    await this.panel.show();
    if(revision===this.visibilityRevision) { this.shown=true; }
    // Hardware/handover may change while native show is awaiting completion.
    if(!this.allowed()) { await this.hidePanel(); }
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
    const docked=this.preferredDocked && this.policy.size!==PanelSize.Sliver;
    if(docked!==this.docked) {
      this.modeChanging=true;
      await this.hidePanel();this.panel.changeFlag(docked ? inputMethodEngine.PanelFlag.FLG_FIXED : inputMethodEngine.PanelFlag.FLG_FLOATING);
      this.docked=docked;flagChanged=true;
    }
    await this.layout(false);
    if(flagChanged && this.allowed()) { await this.present(); }
  }
  private async layout(initial: boolean): Promise<void> {
    const screen=display.getDefaultDisplaySync();this.density=screen.densityPixels;
    const size=this.policy.size,dimensions=panelDimensions(size);
    this.width=this.docked ? screen.width : Math.floor(Math.min(dimensions[0]*this.density,screen.width-32*this.density));
    this.height=Math.floor(Math.min(dimensions[1]*this.density,screen.height-128*this.density));
    const saved=this.positions.get(size);
    if(saved) { this.x=saved.x;this.y=saved.y; }
    else if(size===PanelSize.Sliver) {
      this.x=screen.width-this.width-16*this.density;
      this.y=screen.height-this.height-80*this.density;
    } else if(initial) {
      this.x=(screen.width-920*this.density)/2;
      this.y=screen.height-408*this.density-88*this.density;
    }
    AppStorage.setOrCreate('panelCompact',size===PanelSize.Compact);
    AppStorage.setOrCreate('panelSliver',size===PanelSize.Sliver);
    AppStorage.setOrCreate('panelDocked',this.docked);
    await this.panel.resize(this.width,this.height);
    if(!this.docked) {
      const pos=clampPanel(this.x,this.y,this.width,this.height,screen.width,screen.height-64*this.density,16*this.density);
      this.x=pos.x;this.y=pos.y;await this.panel.moveTo(this.x,this.y);
      if(!saved) { this.positions.set(size,new PanelPosition(this.x,this.y)); }
    }
    this.laidOutSize=size;
  }
  begin(displayX: number,displayY: number,windowX: number,windowY: number): void {
    if(!this.alive || this.docked || this.changing) { return; }
    if(this.nativeWindow) { this.capturePosition(); }
    else { this.x=Math.round((displayX-windowX)*this.density);this.y=Math.round((displayY-windowY)*this.density); }
    try { this.panel.startMoving();this.dragging=true;AppStorage.setOrCreate('panelDragging',true); }
    catch { AppStorage.setOrCreate('imeStatus','Native panel dragging unavailable'); }
  }
  move(displayX: number,displayY: number,windowX: number,windowY: number): void {
    if(!this.dragging || !this.alive) { return; }
    if(this.nativeWindow) { this.capturePosition(); }
    else { this.x=Math.round((displayX-windowX)*this.density);this.y=Math.round((displayY-windowY)*this.density); }
  }
  end(): void { this.dragging=false;AppStorage.setOrCreate('panelDragging',false); }
  cancel(): void { this.end(); }
  private async savePreference(): Promise<void> {
    try { await this.preferenceStore?.write(new PanelPreference(this.policy.size,this.preferredDocked)); }
    catch { AppStorage.setOrCreate('imeStatus','Keyboard layout could not be saved'); }
  }
  setSize(size: PanelSize): Promise<void> {
    return this.enqueue(async()=>{ this.policy.select(size);await this.savePreference();await this.applyMode(); });
  }
  cycle(): Promise<void> {
    return this.enqueue(async()=>{ this.policy.select(nextPanelSize(this.policy.size));await this.savePreference();await this.applyMode(); });
  }
  isChangingMode(): boolean { return this.modeChanging; }
  toggle(): Promise<void> {
    return this.enqueue(async()=>{
      this.preferredDocked=!this.docked;
      await this.savePreference();
      await this.applyMode();
    });
  }
  dispose(): void {
    this.alive=false;this.cancel();this.hardware.dispose();display.off('change',this.displayChange);
    try { this.panel.off('show',this.panelShown);this.panel.off('hide',this.panelHidden); } catch {}
    try { this.nativeWindow?.off('windowRectChange',this.rectChanged); } catch {}
    this.nativeWindow=undefined;
    if(FloatingPanel.current===this) { FloatingPanel.current=undefined; }
  }
}
