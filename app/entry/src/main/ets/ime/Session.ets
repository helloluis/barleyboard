import { inputMethodEngine } from '@kit.IMEKit';
import { WordPort, WordWriter } from '../core/WordWriter';

class ClientPort implements WordPort {
  private client: inputMethodEngine.InputClient;
  private generation: number;
  constructor(client: inputMethodEngine.InputClient, generation: number) {
    this.client = client; this.generation = generation;
  }
  private check(): void {
    if (Session.generation !== this.generation) { throw new Error('Editor changed'); }
  }
  async cursor(): Promise<number> { this.check(); return this.client.getTextIndexAtCursor(); }
  async preview(text: string): Promise<void> {
    this.check(); await this.client.setPreviewText(text, { start: -1, end: -1 });
  }
  async finish(): Promise<void> { this.check(); await this.client.finishTextPreview(); }
  async insert(text: string): Promise<void> { this.check(); await this.client.insertText(text); }
  async erase(): Promise<void> { this.check(); await this.client.deleteForward(1); }
}

// No editor text retrieval, input logging, storage or network. Only cursor/type metadata.
export class Session {
  static client: inputMethodEngine.InputClient | undefined = undefined;
  static generation: number = 0;
  private static queue: Promise<void> = Promise.resolve();
  private static writer: WordWriter | undefined = undefined;
  private static gesture: number = 0;

  static attributes(attribute: inputMethodEngine.EditorAttribute): void {
    Session.writer?.invalidate();
    const allowed = attribute.inputPattern === inputMethodEngine.PATTERN_TEXT ||
      attribute.inputPattern === inputMethodEngine.PATTERN_NULL;
    AppStorage.setOrCreate('glideAllowed', allowed);
    AppStorage.setOrCreate('canReplace', false);
    const client = Session.client;
    if (client) {
      Session.writer = new WordWriter(new ClientPort(client, Session.generation),
        allowed && attribute.isTextPreviewSupported === true);
    }
    AppStorage.setOrCreate('imeStatus', allowed ? 'Glide and lift to enter a word' : 'Gliding off for this field type');
  }
  static attach(client: inputMethodEngine.InputClient): void {
    Session.detach();
    Session.client = client;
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
    Session.generation++; Session.client = undefined;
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
  static backspace(): Promise<void> { return Session.run((writer: WordWriter) => writer.backspace()); }
  static commit(): Promise<void> { return Session.run((writer: WordWriter) => writer.commit()); }
}
