import { inputMethod } from '@kit.IMEKit';

@Entry
@Component
struct Index {
  @State status: string = 'English glide typing · offline · floating keyboard';
  build() {
    Column({ space: 20 }) {
      Text('Barleyboard').fontSize(28).fontColor('#F1F0EB')
      Text(this.status).fontSize(18).fontColor('#BBC4C7')
      Text('Glide and lift to enter a word. Drag the dotted grip to reposition the keyboard. Double-tap the grip to cycle Large, Compact and Sliver. Attached hardware keyboards default to the corner sliver. The Dock menu also offers size and docking controls.').fontSize(16).fontColor('#F1F0EB')
      Button('Open system keyboard chooser').onClick(() => {
        inputMethod.getSetting().showOptionalInputMethods().catch(() => {
          this.status = 'System chooser unavailable; no settings were changed.';
        });
      })
      Text('Experimental v0.0.4. Keep your existing keyboard available. No personal vocabulary, typing logs or network access.').fontSize(16).fontColor('#BBC4C7')
    }.padding(36).width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor('#1C2226')
  }
}
