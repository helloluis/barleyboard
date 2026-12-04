// SPDX-License-Identifier: Apache-2.0
import { inputDevice } from '@kit.InputKit';
import { HardwareState } from '../core/PanelPolicy';

// No Bluetooth scan permission, key monitoring, device names, or device-ID logging.
export class HardwareKeyboard {
  state: HardwareState=HardwareState.Unknown;
  private alive: boolean=true;
  private revision: number=0;
  private subscribed: boolean=false;
  private changed: (state: HardwareState) => void;
  private listener: (event: inputDevice.DeviceListener) => void=(_event: inputDevice.DeviceListener)=>{ this.refresh(); };
  constructor(changed: (state: HardwareState)=>void) {
    this.changed=changed;
    try { inputDevice.on('change',this.listener);this.subscribed=true; } catch {}
  }
  private async query(): Promise<HardwareState> {
    try {
      const ids=await inputDevice.getDeviceList();
      const types=await Promise.all(ids.map((id: number)=>inputDevice.getKeyboardType(id)));
      return types.some((type: inputDevice.KeyboardType)=>type===inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) ?
        HardwareState.Present : HardwareState.Absent;
    } catch { return HardwareState.Unknown; }
  }
  async refresh(): Promise<HardwareState> {
    const revision=++this.revision;
    let timer: number=-1;
    const timeout=new Promise<HardwareState>((resolve)=>{ timer=setTimeout(()=>resolve(HardwareState.Unknown),500); });
    const state=await Promise.race([this.query(),timeout]);
    if(timer>=0) { clearTimeout(timer); }
    if(this.alive && revision===this.revision) { this.state=state;this.changed(state); }
    return this.state;
  }
  dispose(): void {
    this.alive=false;this.revision++;
    if(this.subscribed) { try { inputDevice.off('change',this.listener); } catch {} }
  }
}
