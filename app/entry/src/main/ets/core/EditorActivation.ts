// SPDX-License-Identifier: Apache-2.0
// A live attachment AND a show request for that attachment are required.
// No document text, app identity, placeholder or keystroke is retrieved/logged.
export interface EditorProbe {
  getTextIndexAtCursor(): Promise<number>;
}

export class EditorActivation {
  private client: EditorProbe | undefined = undefined;
  private requested: boolean = false;
  private revision: number = 0;

  attach(client: EditorProbe): void {
    this.client=client;this.requested=false;this.revision++;
  }
  stop(): void { this.client=undefined;this.hide(); }
  hide(): void { this.requested=false;this.revision++; }
  showRequested(): void {
    // An orphan show event must not be inherited by a later attachment.
    if(this.client) { this.requested=true;this.revision++; }
  }
  allows(): boolean { return this.client!==undefined && this.requested; }
  async validate(): Promise<boolean> {
    const client=this.client, revision=this.revision;
    if(!client || !this.requested) { return false; }
    let timer: number=-1;
    try {
      const timeout=new Promise<number>((resolve)=>{ timer=setTimeout(()=>resolve(-1),500); });
      const cursor=await Promise.race([client.getTextIndexAtCursor(),timeout]);
      const current=this.client===client && this.revision===revision && this.requested;
      const valid=Number.isInteger(cursor) && cursor>=0;
      if(current && !valid) { this.hide(); }
      return current && valid;
    } catch {
      if(this.client===client && this.revision===revision) { this.hide(); }
      return false;
    } finally { if(timer>=0) { clearTimeout(timer); } }
  }
}
