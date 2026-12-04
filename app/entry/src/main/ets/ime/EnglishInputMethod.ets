import { InputMethodExtensionAbility, inputMethodEngine } from '@kit.IMEKit';
import { Session } from './Session';
import { Lexicon } from '../core/Lexicon';
import { util } from '@kit.ArkTS';
import { FloatingPanel } from './FloatingPanel';

export default class EnglishInputMethod extends InputMethodExtensionAbility {
  private engine: inputMethodEngine.InputMethodAbility | undefined = undefined;
  private panel: inputMethodEngine.Panel | undefined = undefined;
  private delegate: inputMethodEngine.KeyboardDelegate | undefined = undefined;
  private visible: boolean = false;
  private destroyed: boolean = false;
  private panelReady: boolean = false;
  private floating: FloatingPanel | undefined = undefined;
  private stopListener: () => void = () => { this.visible=false;this.floating?.cancel();Session.detach(); };

  onCreate(): void {
    this.destroyed = false;
    try {
      const data = this.context.resourceManager.getRawFileContentSync('english.tsv');
      Lexicon.engine.loadTSV(util.TextDecoder.create('utf-8').decodeToString(data));
      Lexicon.ready = true;
    } catch { AppStorage.setOrCreate('imeStatus', 'English dictionary failed to load'); }
    this.engine = inputMethodEngine.getInputMethodAbility();
    this.engine.on('inputStart', (_controller: inputMethodEngine.KeyboardController,
      client: inputMethodEngine.InputClient) => { Session.attach(client);this.floating?.editorStarted(); });
    this.engine.on('inputStop', this.stopListener);
    this.engine.on('discardTypingText', () => { Session.discard(); });
    this.delegate = inputMethodEngine.getKeyboardDelegate();
    this.delegate.on('selectionChange', (_oldBegin: number, _oldEnd: number, begin: number, end: number) => { Session.selection(begin, end); });
    this.delegate.on('editorAttributeChanged', (attribute: inputMethodEngine.EditorAttribute) => { Session.attributes(attribute); });
    this.engine.on('keyboardShow', () => {
      this.visible = true;
      if(this.panelReady) { this.floating?.show(); }
    });
    this.engine.on('keyboardHide', () => {
      // A flag transition intentionally hides the panel; do not issue a second hide.
      // inputStop still detaches the client if the editor actually loses focus.
      if (this.floating?.isChangingMode()) { return; }
      this.visible = false;
      this.floating?.cancel();
      Session.commit();
      this.panel?.hide().catch(() => {});
    });
    this.createPanel();
  }

  private async createPanel(): Promise<void> {
    const engine = this.engine;
    if (!engine) { return; }
    try {
      const panel = await engine.createPanel(this.context, {
        type: inputMethodEngine.PanelType.SOFT_KEYBOARD,
        flag: inputMethodEngine.PanelFlag.FLG_FLOATING
      });
      if (this.destroyed) { await engine.destroyPanel(panel); return; }
      this.panel = panel;
      this.floating = new FloatingPanel(panel,()=>this.visible && !this.destroyed);
      await this.floating.initialize();
      await panel.setUiContent('pages/Keyboard');
      this.panelReady=true;
      if(this.visible && !this.destroyed) { await this.floating.show(); }
    } catch { AppStorage.setOrCreate('imeStatus', 'Native panel initialization failed'); }
  }

  onDestroy(): void {
    this.destroyed = true;this.panelReady=false;
    this.floating?.dispose();this.floating=undefined;
    Session.detach();
    this.engine?.off('discardTypingText');
    this.delegate?.off('selectionChange');
    this.delegate?.off('editorAttributeChanged');
    this.delegate = undefined;
    this.engine?.off('inputStart');
    this.engine?.off('inputStop', this.stopListener);
    this.engine?.off('keyboardShow');
    this.engine?.off('keyboardHide');
    if (this.panel) { this.engine?.destroyPanel(this.panel).catch(() => {}); }
    this.panel = undefined;
    this.engine = undefined;
  }
}
