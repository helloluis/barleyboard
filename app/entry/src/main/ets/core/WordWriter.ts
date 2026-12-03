/* SPDX-License-Identifier: Apache-2.0
 * Ephemeral composition only. Never reads editor text or stores/logs vocabulary.
 */
export interface WordPort {
  cursor(): Promise<number>;
  preview(text: string): Promise<void>;
  finish(): Promise<void>;
  insert(text: string): Promise<void>;
  erase(): Promise<void>;
}

export class WordWriter {
  private expected: number = -1;
  private previewOwned: boolean = false;
  private prefix: string = '';
  private previewStart: number = -1;
  private separator: boolean = false;
  private busy: boolean = false;
  private lastGesture: number = -1;
  constructor(private port: WordPort, private supportsPreview: boolean) {}

  invalidate(): void {
    this.expected = -1; this.previewOwned = false; this.prefix = ''; this.previewStart = -1; this.separator = false;
  }
  selection(begin: number, end: number): void {
    if (!this.busy && (begin !== end || end !== this.expected)) { this.invalidate(); }
  }
  canReplace(): boolean { return this.previewOwned; }
  private async check(): Promise<number> {
    const cursor = await this.port.cursor();
    if (cursor !== this.expected) { this.invalidate(); }
    return cursor;
  }
  private async finish(): Promise<void> {
    if (this.previewOwned) { await this.port.finish(); this.previewOwned = false; }
  }
  async word(word: string, gesture: number): Promise<void> {
    if (gesture <= this.lastGesture || !/^[a-z]{1,32}$/.test(word)) { return; }
    this.lastGesture = gesture; // Claim before asynchronous work: never replay uncertain writes.
    this.busy = true;
    try {
      const start = await this.check(); await this.finish();
      this.previewStart = start;
      this.prefix = this.separator ? ' ' : '';
      if (this.supportsPreview) {
        await this.port.preview(this.prefix + word); this.previewOwned = true;
      } else { await this.port.insert(this.prefix + word); }
      this.separator = true; this.expected = start + this.prefix.length + word.length;
    } catch (error) { this.invalidate(); throw error; }
    finally { this.busy = false; }
  }
  async alternative(word: string): Promise<void> {
    this.busy = true;
    try {
      await this.check();
      if (!this.previewOwned || !/^[a-z]{1,32}$/.test(word)) { return; }
      // -1/-1 addresses only the platform's active preview, never a guessed text range.
      await this.port.preview(this.prefix + word);
      this.expected = this.previewStart + this.prefix.length + word.length;
    } catch (error) { this.invalidate(); throw error; }
    finally { this.busy = false; }
  }
  async text(text: string): Promise<void> {
    this.busy = true;
    try {
      const start = await this.check(); await this.finish();
      const separator = this.separator && /^[a-zA-Z0-9]/.test(text) ? ' ' : '';
      await this.port.insert(separator + text);
      this.separator = /^[.,!?;:]$/.test(text);
      // insertText may resolve before the editor updates cursor metadata.
      // Predict only the end of our own write; selection events validate it.
      this.expected = start + separator.length + text.length;
    } catch (error) { this.invalidate(); throw error; }
    finally { this.busy = false; }
  }
  async backspace(): Promise<void> {
    this.busy = true;
    try {
      await this.check(); await this.finish(); await this.port.erase(); this.invalidate();
    } catch (error) { this.invalidate(); throw error; }
    finally { this.busy = false; }
  }
  async commit(): Promise<void> {
    this.busy = true;
    try { await this.check(); await this.finish(); }
    finally { this.invalidate(); this.busy = false; }
  }
}
