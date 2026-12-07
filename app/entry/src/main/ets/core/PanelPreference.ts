// SPDX-License-Identifier: Apache-2.0
import { PanelSize } from './PanelPolicy';

export class PanelPreference {
  constructor(public size: PanelSize=PanelSize.Large,public docked: boolean=false) {}
}
export interface PanelPreferenceStore {
  read(): PanelPreference;
  write(value: PanelPreference): Promise<void>;
}
