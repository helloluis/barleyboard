// SPDX-License-Identifier: Apache-2.0
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { PanelPreference,PanelPreferenceStore } from '../core/PanelPreference';
import { PanelSize } from '../core/PanelPolicy';

// Private application preferences. No editor text, vocabulary or device IDs.
// One atomic value prevents a torn size/mode pair; only explicit UI choices write.
export class PanelPreferences implements PanelPreferenceStore {
  private store: preferences.Preferences | undefined=undefined;
  constructor(context: common.Context) {
    try { this.store=preferences.getPreferencesSync(context,{name:'keyboard-panel'}); }
    catch { AppStorage.setOrCreate('imeStatus','Keyboard layout preferences unavailable'); }
  }
  read(): PanelPreference {
    try {
      const value=this.store?.getSync('layout-v1','0:f');
      if(typeof value==='string' && /^[012]:[fd]$/.test(value)) {
        return new PanelPreference(Number(value[0]) as PanelSize,value[2]==='d');
      }
    } catch {}
    return new PanelPreference();
  }
  async write(value: PanelPreference): Promise<void> {
    if(!this.store) { throw new Error('Layout preferences unavailable'); }
    this.store.putSync('layout-v1',`${value.size}:${value.docked ? 'd' : 'f'}`);
    await this.store.flush();
  }
}
