import { InputMethodExtensionAbility, inputMethodEngine, inputMethod, InputMethodSubtype } from '@kit.IMEKit';
import { KeySound } from './KeySound';
import { Session } from './Session';
import { Lexicon } from '../core/Lexicon';
import { util } from '@kit.ArkTS';
import { PanelPreferences } from './PanelPreferences';
import { FloatingPanel } from './FloatingPanel';
import { EditorActivation } from '../core/EditorActivation';

export default class EnglishInputMethod extends InputMethodExtensionAbility {
  private engine: inputMethodEngine.InputMethodAbility | undefined = undefined;
  private panel: inputMethodEngine.Panel | undefined = undefined;
  private delegate: inputMethodEngine.KeyboardDelegate | undefined = undefined;
  private visible: boolean = false;
  private activation: EditorActivation = new EditorActivation();
  private destroyed: boolean = false;
  private panelReady: boolean = false;
  private floating: FloatingPanel | undefined = undefined;
  private imeSetting: inputMethod.InputMethodSetting | undefined = undefined;
  private imeListener: (property: inputMethod.InputMethodProperty, subtype: InputMethodSubtype) => void =
    (property: inputMethod.InputMethodProperty, _subtype: InputMethodSubtype) => {
      this.floating?.otherKeyboard(property.name !== 'dev.foldae.englishkeyboard');
    };
  private stopListener: () => void = () => { this.visible=false;this.activation.stop();this.floating?.editorStopped();Session.detach(); };

  private soundModeListener: (mode: inputMethodEngine.SecurityMode) => void = (mode: inputMethodEngine.SecurityMode) => {
    KeySound.dispose();KeySound.initialize(this.context,mode===inputMethodEngine.SecurityMode.FULL);
  };

  onCreate(): void {
    this.destroyed = false;
    try {
      const data = this.context.resourceManager.getRawFileContentSync('english.tsv');
      Lexicon.engine.loadTSV(util.TextDecoder.create('utf-8').decodeToString(data));
      Lexicon.ready = true;
    } catch { AppStorage.setOrCreate('imeStatus', 'English dictionary failed to load'); }
    this.engine = inputMethodEngine.getInputMethodAbility();
    try {
      KeySound.initialize(this.context,this.engine.getSecurityMode()===inputMethodEngine.SecurityMode.FULL);
      this.engine.on('securityModeChange',this.soundModeListener);
    } catch { KeySound.initialize(this.context,false); }
    try { this.imeSetting=inputMethod.getSetting();this.imeSetting.on('imeChange',this.imeListener); } catch {}
    this.engine.on('inputStart', (_controller: inputMethodEngine.KeyboardController,
      client: inputMethodEngine.InputClient) => {
        this.visible=false;this.activation.attach(client);
        Session.attach(client,_controller);this.floating?.editorStarted();
      });
    this.engine.on('inputStop', this.stopListener);
    this.engine.on('discardTypingText', () => { Session.discard(); });
    this.delegate = inputMethodEngine.getKeyboardDelegate();
    this.delegate.on('selectionChange', (_oldBegin: number, _oldEnd: number, begin: number, end: number) => { Session.selection(begin, end); });
    this.delegate.on('editorAttributeChanged', (attribute: inputMethodEngine.EditorAttribute) => { Session.attributes(attribute); });
    this.engine.on('keyboardShow', () => {
      this.floating?.showRequested();
      this.activation.showRequested();this.visible=this.activation.allows();
      if(this.panelReady) { this.floating?.show(); }
    });
    this.engine.on('keyboardHide', () => {
      // Preserve the physically verified docking self-hide guard, scoped only to
      // actual flag transitions. Framework hide, inputStop and hardware hiding win.
      if (this.floating?.isChangingMode()) { return; }
      this.visible = false;this.activation.hide();this.floating?.systemHidden();
      this.floating?.cancel();
      Session.commit();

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
      this.floating = new FloatingPanel(panel,()=>this.visible && this.activation.allows() && !this.destroyed,()=>this.activation.validate(),new PanelPreferences(this.context));
      await this.floating.initialize();
      try { this.floating.otherKeyboard(inputMethod.getCurrentInputMethod().name !== 'dev.foldae.englishkeyboard'); } catch {}
      if(Session.client) { this.floating.editorStarted(); }
      await panel.setUiContent('pages/Keyboard');
      this.panelReady=true;
      if(this.visible && !this.destroyed) { await this.floating.show(); }
    } catch { AppStorage.setOrCreate('imeStatus', 'Native panel initialization failed'); }
  }

  onDestroy(): void {
    KeySound.dispose();
    this.destroyed = true;this.panelReady=false;this.activation.stop();
    this.floating?.dispose();this.floating=undefined;
    Session.detach();
    try { this.imeSetting?.off('imeChange',this.imeListener); } catch {}
    this.imeSetting=undefined;
    this.engine?.off('securityModeChange',this.soundModeListener);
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
