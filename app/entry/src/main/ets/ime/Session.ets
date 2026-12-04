import { inputMethodEngine } from '@kit.IMEKit';
import { WordPort, WordWriter } from '../core/WordWriter';
import tabKey from 'libbarleytab.so';

class ClientPort implements WordPort {
  private client: inputMethodEngine.InputClient;
  private generation: number;
  private plain: boolean;
  constructor(client: inputMethodEngine.InputClient, generation: number, plain: boolean = false) {
    this.client = client; this.generation = generation; this.plain = plain;
  }
  private check(): void {
    if (Session.generation !== this.generation) { throw new Error('Editor changed'); }
  }
  async cursor(): Promise<number> { this.check(); return this.client.getTextIndexAtCursor(); }
  async separatorNeeded(): Promise<boolean | undefined> {
    this.check();
    if (!this.plain) { return undefined; }
    try {
      // One transient character in ordinary text fields only; never retain or log it.
      const before = await this.client.getForward(1); this.check();
      return before.length > 0 && !/[\s([{'"\-\/]/.test(before);
    } catch { return undefined; }
  }
  async separatorAfter(): Promise<boolean> {
    this.check();
    if (!this.plain) { return false; }
    try {
      const after = await this.client.getBackward(1); this.check();
      return /^[a-zA-Z0-9]$/.test(after);
    } catch { return false; }
  }
  async preview(text: string): Promise<void> {
    this.check(); await this.client.setPreviewText(text, { start: -1, end: -1 });
  }
  async finish(): Promise<void> { this.check(); await this.client.finishTextPreview(); }
  async insert(text: string): Promise<void> { this.check(); await this.client.insertText(text); }
  async erase(): Promise<void> { this.check(); await this.client.deleteForward(1); }
}

// No input logging, storage or network. Plain-field spacing classifies at most one transient character on each side of the cursor.
export class Session {
  static client: inputMethodEngine.InputClient | undefined = undefined;
  static generation: number = 0;
  private static controller: inputMethodEngine.KeyboardController | undefined = undefined;
  private static queue: Promise<void> = Promise.resolve();
  private static writer: WordWriter | undefined = undefined;
  private static gesture: number = 0;
  private static pattern: number | undefined = undefined;
  private static preview: boolean = false;

  static attributes(attribute: inputMethodEngine.EditorAttribute): void {
    const preview = attribute.isTextPreviewSupported === true;
    if (Session.pattern === attribute.inputPattern && Session.preview === preview) { return; }
    Session.pattern = attribute.inputPattern; Session.preview = preview;
    Session.writer?.invalidate();
    const allowed = attribute.inputPattern === inputMethodEngine.PATTERN_TEXT ||
      attribute.inputPattern === inputMethodEngine.PATTERN_NULL;
    AppStorage.setOrCreate('glideAllowed', allowed);
    AppStorage.setOrCreate('canReplace', false);
    const client = Session.client;
    if (client) {
      Session.writer = new WordWriter(new ClientPort(client, Session.generation, allowed),
        allowed && attribute.isTextPreviewSupported === true);
    }
    AppStorage.setOrCreate('imeStatus', allowed ? 'Glide and lift to enter a word' : 'Gliding off for this field type');
  }
  static attach(client: inputMethodEngine.InputClient, controller?: inputMethodEngine.KeyboardController): void {
    if (Session.client === client) { Session.controller=controller;return; }
    Session.detach();
    Session.client = client;Session.controller=controller;
    AppStorage.setOrCreate('imeAttached', true);
    const generation = Session.generation;
    // Direct taps remain available while editor metadata is pending.
    Session.writer = new WordWriter(new ClientPort(client, generation), false);
    client.getEditorAttribute().then((attribute: inputMethodEngine.EditorAttribute) => {
      if (generation === Session.generation) { Session.attributes(attribute); }
    }).catch(() => { AppStorage.setOrCreate('imeStatus', 'Editor type unavailable; taps only'); });
  }
  static detach(): void {
    Session.writer?.invalidate(); Session.writer = undefined;
    Session.generation++; Session.client = undefined;Session.controller=undefined; Session.pattern = undefined; Session.preview = false;
    AppStorage.setOrCreate('imeAttached', false);
    AppStorage.setOrCreate('imeGeneration', Session.generation);
    AppStorage.setOrCreate('glideAllowed', false);
    AppStorage.setOrCreate('canReplace', false);
  }
  static selection(begin: number, end: number): void {
    Session.writer?.selection(begin, end);
    AppStorage.setOrCreate('canReplace', Session.writer?.canReplace() ?? false);
  }
  static discard(): void {
    Session.writer?.invalidate(); AppStorage.setOrCreate('canReplace', false);
  }
  private static run(action: (writer: WordWriter) => Promise<void>): Promise<void> {
    const writer = Session.writer, generation = Session.generation;
    Session.queue = Session.queue.then(async () => {
      if (!writer || generation !== Session.generation || writer !== Session.writer) { return; }
      try { await action(writer); }
      catch { AppStorage.setOrCreate('imeStatus', 'Input operation failed; not retried to avoid duplication'); }
      if (generation === Session.generation) {
        AppStorage.setOrCreate('canReplace', writer.canReplace());
      }
    });
    return Session.queue;
  }
  static word(value: string): Promise<void> {
    const gesture = ++Session.gesture;
    return Session.run((writer: WordWriter) => writer.word(value, gesture));
  }
  static alternative(value: string): Promise<void> {
    return Session.run((writer: WordWriter) => writer.alternative(value));
  }
  static insert(value: string): Promise<void> {
    return Session.run((writer: WordWriter) => writer.text(value));
  }
  static literal(value: string): Promise<void> {
    return Session.run((writer: WordWriter) => writer.literal(value));
  }
  static tab(): Promise<void> {
    const client = Session.client, generation = Session.generation;
    return Session.run(async (writer: WordWriter) => {
      await writer.commit();
      if (!client || generation !== Session.generation || client !== Session.client) { return; }
      // Validate the still-attached editor immediately before a real system key event.
      await client.getTextIndexAtCursor();
      if (generation !== Session.generation || client !== Session.client) { return; }
      const result = tabKey.pressTab();
      const message = result === 0 ? 'Tab sent' : result === -1 ?
        'Allow the system prompt, refocus the editor, then tap Tab again' :
        result === -2 ? 'Tab requires system authorization; no text inserted' :
        'Tab unavailable (' + result.toString() + '); no text inserted';
      AppStorage.setOrCreate('imeStatus', message);
    });
  }
  static backspace(): Promise<void> { return Session.run((writer: WordWriter) => writer.backspace()); }
  static async close(): Promise<void> {
    const generation=Session.generation,controller=Session.controller;
    await Session.commit();
    if(generation!==Session.generation || !controller) { return; }
    try { await controller.hide(); }
    catch { AppStorage.setOrCreate('imeStatus','System keyboard dismissal unavailable'); }
  }
  static commit(): Promise<void> { return Session.run((writer: WordWriter) => writer.commit()); }
}
