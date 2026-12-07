// SPDX-License-Identifier: Apache-2.0
import { inputDevice,KeyCode } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { HardwareState } from '../core/PanelPolicy';

// No Bluetooth scan permission, key monitoring, device names, or device-ID logging.
export class HardwareKeyboard {
  state: HardwareState=HardwareState.Unknown;
  private alive: boolean=true;
  private revision: number=0;
  private subscribed: boolean=false;
  private profile: string='';
  private changed: (state: HardwareState) => void;
  private listener: (event: inputDevice.DeviceListener) => void=(_event: inputDevice.DeviceListener)=>{
    // A previous Absent result is no longer authoritative after topology changes.
    // Block queued/native show events while the bounded fresh query completes.
    if(!this.alive) { return; }
    this.state=HardwareState.Unknown;this.changed(this.state);this.refresh();
  };
  constructor(changed: (state: HardwareState)=>void) {
    this.changed=changed;
    try { inputDevice.on('change',this.listener);this.subscribed=true; } catch {}
  }
  private async query(): Promise<HardwareState> {
    try {
      const ids=await inputDevice.getDeviceList();
      const types=await Promise.all(ids.map((id: number)=>inputDevice.getKeyboardType(id)));
      if(types.some((type: inputDevice.KeyboardType)=>type===inputDevice.KeyboardType.ALPHABETIC_KEYBOARD)) {
        return HardwareState.Present;
      }
      // UNKNOWN also describes built-in buttons/sensors. Check static key
      // capabilities, never key events, rather than suppressing forever for them.
      const unknown=ids.filter((_id: number,index: number)=>types[index]===inputDevice.KeyboardType.UNKNOWN);
      const supported=await Promise.all(unknown.map((id: number)=>inputDevice.supportKeys(id,
        [KeyCode.KEYCODE_A,KeyCode.KEYCODE_E,KeyCode.KEYCODE_M,KeyCode.KEYCODE_Q,KeyCode.KEYCODE_Z])));
      if(supported.some((keys: boolean[])=>keys.length!==5)) { return HardwareState.Unknown; }
      const full=unknown.filter((_id: number,index: number)=>supported[index].every((key: boolean)=>key));
      const information=await Promise.all(full.map((id: number)=>inputDevice.getDeviceInfo(id)));
      const alphabetic=information.filter((info: inputDevice.InputDeviceData)=>info.sources.includes('keyboard')).length;
      const partial=supported.filter((keys: boolean[])=>keys.some((key: boolean)=>key) && !keys.every((key: boolean)=>key)).length;
      // One aggregate hardware profile per change; no names/IDs/editor/key events.
      const profile=`${ids.length}:${unknown.length}:${partial}:${alphabetic}`;
      if(profile!==this.profile) {
        this.profile=profile;
        hilog.info(0x0000,'BarleyHardware','Device count %{public}d; unclassified %{public}d; partial-alpha %{public}d; full-keyboard %{public}d',ids.length,unknown.length,partial,alphabetic);
      }
      return alphabetic>0 ? HardwareState.Present : HardwareState.Absent;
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
