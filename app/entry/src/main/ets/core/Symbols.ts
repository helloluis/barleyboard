/* SPDX-License-Identifier: Apache-2.0 */
// Exactly one literal ASCII character per existing letter-key position.
export const SYMBOL_PAGES: string[] = [
  '1234567890~`[]{}|\\_=+-*/<>',
  '@#$%&*()?!:;"\',.\\/+-=^_~`|'
];
export function symbolAt(letter: string, page: number): string {
  const index = 'qwertyuiopasdfghjklzxcvbnm'.indexOf(letter);
  return index < 0 ? '' : SYMBOL_PAGES[page === 1 ? 1 : 0][index];
}
