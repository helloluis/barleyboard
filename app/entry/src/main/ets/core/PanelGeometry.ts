// SPDX-License-Identifier: Apache-2.0
// Geometry only. Never stores editor text or vocabulary.
export class PanelPosition {
  constructor(public x: number, public y: number) {}
}
export function clampPanel(x: number, y: number, width: number, height: number,
  screenWidth: number, screenHeight: number, margin: number): PanelPosition {
  const right = Math.max(0, screenWidth - width - margin);
  const bottom = Math.max(0, screenHeight - height - margin);
  return new PanelPosition(Math.round(Math.max(Math.min(margin, right), Math.min(right, x))),
    Math.round(Math.max(Math.min(margin, bottom), Math.min(bottom, y))));
}
