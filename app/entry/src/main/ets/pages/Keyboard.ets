import { Session } from '../ime/Session';
import { Lexicon } from '../core/Lexicon';
import { Point, squared, Candidate } from '../core/Glide';
import { FloatingPanel } from '../ime/FloatingPanel';
import { PanelSize } from '../core/PanelPolicy';
import { GripGesture, GripAction } from '../core/GripGesture';

@Entry
@Component
struct Keyboard {
  @StorageLink('imeAttached') attached: boolean = false;
  @StorageLink('canReplace') canReplace: boolean = false;
  @StorageLink('glideAllowed') glideAllowed: boolean = false;
  @StorageLink('imeGeneration') @Watch('clear') generation: number = 0;
  @StorageLink('imeStatus') status: string = 'Glide and lift to enter a word';
  @StorageLink('panelDocked') docked: boolean = false;
  @StorageLink('panelDragging') @Watch('clear') dragging: boolean = false;
  @StorageLink('panelSliver') @Watch('modeChanged') sliver: boolean = true;
  @StorageLink('panelCompact') @Watch('repaint') compact: boolean = false;
  @State sizeMenuVisible: boolean = false;
  @State shifted: boolean = false;
  @State symbols: boolean = false;
  @State choices: string[] = [];
  private canvas: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private points: Point[] = [];
  private gestureGeneration: number = -1;
  private pointer: number = -1;
  private gripGesture: GripGesture = new GripGesture();
  private symbolKeys: string = '1234567890@#$%&*()-!?/;:"+';

  private clear(): void {
    this.points = []; this.choices = []; this.gestureGeneration = -1;
  }

  private rounded(x: number,y: number,w: number,h: number,r: number): void {
    const c=this.canvas;
    c.beginPath();c.moveTo(x+r,y);c.lineTo(x+w-r,y);c.quadraticCurveTo(x+w,y,x+w,y+r);
    c.lineTo(x+w,y+h-r);c.quadraticCurveTo(x+w,y+h,x+w-r,y+h);
    c.lineTo(x+r,y+h);c.quadraticCurveTo(x,y+h,x,y+h-r);
    c.lineTo(x,y+r);c.quadraticCurveTo(x,y,x+r,y);c.fill();
  }

  private repaint(): void { this.clear();this.paint(); }
  private modeChanged(): void { this.sizeMenuVisible=false;this.clear();this.gripGesture.cancel();this.paint(); }

  private paint(): void {
    const c = this.canvas;
    c.clearRect(0,0,c.width,c.height);
    const sx=c.width/1000, sy=c.height/390;
    let index=0;
    Lexicon.engine.keys.forEach((point: Point, letter: string) => {
      c.fillStyle='#343D43';
      this.rounded((point.x-44)*sx,(point.y-44)*sy,88*sx,108*sy,8);
      c.fillStyle='#F1F0EB';c.font=vp2px(this.compact ? 28 : 32).toString()+'px sans-serif';c.textAlign='center';c.textBaseline='middle';
      const label=this.symbols ? this.symbolKeys[index] : (this.shifted ? letter.toUpperCase() : letter);
      c.fillText(label,point.x*sx,(point.y+8)*sy);index++;
    });
    c.fillStyle=this.shifted ? '#A8C3B1' : '#293238';
    this.rounded(6*sx,266*sy,138*sx,108*sy,8);
    c.fillStyle=this.shifted ? '#18251D' : '#F1F0EB';c.font=vp2px(this.compact ? 26 : 30).toString()+'px sans-serif';
    c.fillText('⇧',75*sx,318*sy);
    c.fillStyle='#293238';this.rounded(856*sx,266*sy,138*sx,108*sy,8);
    c.fillStyle='#F1F0EB';c.fillText('⌫',925*sx,318*sy);
    if(this.points.length>1 && this.glideAllowed && !this.symbols) {
      c.beginPath();c.strokeStyle='#A8C3B1';c.lineWidth=3;c.lineCap='round';
      c.moveTo(this.points[0].x*sx,this.points[0].y*sy);
      for(let i=1;i<this.points.length;i++) { c.lineTo(this.points[i].x*sx,this.points[i].y*sy); }
      c.stroke();
    }
  }

  private drag(event: TouchEvent): void {
    event.stopPropagation();
    if(event.type===TouchType.Cancel || event.touches.length>1) {
      this.gripGesture.cancel();FloatingPanel.current?.cancel();return;
    }
    const t=event.changedTouches[0];if(!t) { return; }
    if(event.type===TouchType.Down) {
      this.clear();this.paint();this.sizeMenuVisible=false;
      this.gripGesture.down(t.id,t.displayX,t.displayY,Date.now());
    } else if(event.type===TouchType.Move) {
      if(this.gripGesture.move(t.id,t.displayX,t.displayY)===GripAction.StartDrag) {
        // Defer native capture until movement exceeds slop, preserving tap/double-tap delivery.
        FloatingPanel.current?.begin(t.displayX,t.displayY,t.windowX,t.windowY);
      }
      FloatingPanel.current?.move(t.displayX,t.displayY,t.windowX,t.windowY);
    } else if(event.type===TouchType.Up) {
      const action=this.gripGesture.up(t.id,t.displayX,t.displayY,Date.now());
      FloatingPanel.current?.end();
      if(action===GripAction.Cycle) { FloatingPanel.current?.cycle(); }
    }
  }

  @Builder
  gripHandle() {
    Column({ space: 5 }) {
      ForEach([0,1,2], (_row: number) => {
        Row({ space: 5 }) { Circle().width(4).height(4).fill('#BBC4C7');Circle().width(4).height(4).fill('#BBC4C7') }
      })
    }.width(this.sliver ? 72 : 52).height(this.sliver ? 44 : (this.compact ? 48 : 56))
      .justifyContent(FlexAlign.Center).backgroundColor('#252E33').borderRadius(this.sliver ? 22 : 10)
      .hitTestBehavior(HitTestMode.Block).onTouch((e: TouchEvent) => { this.drag(e); })
      .accessibilityText('Drag keyboard; double-tap to cycle Large, Compact, Sliver').id('foldae-drag-handle')
  }

  private touch(event: TouchEvent): void {
    if (this.dragging || !this.attached || this.canvas.width <= 0 || this.canvas.height <= 0) { return; }
    if (event.type === TouchType.Cancel || event.touches.length > 1) { this.clear();this.paint();return; }
    const touch = event.changedTouches[0];
    if (!touch) { return; }
    const point = new Point(touch.x*1000/this.canvas.width,touch.y*390/this.canvas.height);
    if (event.type === TouchType.Down) {
      this.clear();this.pointer=touch.id;this.gestureGeneration = Session.generation;this.points.push(point);
    } else if (touch.id!==this.pointer) { return; } else if (this.gestureGeneration === Session.generation && this.points.length > 0) {
      if (this.points.length >= 1024) { this.clear();this.paint();return; }
      if (squared(this.points[this.points.length-1],point)>25) { this.points.push(point); }
    }
    if (event.type === TouchType.Up && this.points.length > 0) {
      const start = this.points[0];
      const moved = this.points.some((p: Point) => squared(start,p)>900);
      if (!moved && point.y>260 && point.x<150) {
        this.shifted=!this.shifted;
      } else if (!moved && point.y>260 && point.x>850) {
        Session.backspace();this.choices=[];
      } else if (!moved) {
        let best = '';let distance = 10000;
        Lexicon.engine.keys.forEach((p: Point,letter: string) => {
          const d = squared(point,p);if(d<distance) { best=letter;distance=d; }
        });
        if(best) {
          if(this.symbols) { best=this.symbolKeys['qwertyuiopasdfghjklzxcvbnm'.indexOf(best)]; }
          else if(this.shifted) { best=best.toUpperCase();this.shifted=false; }
          Session.insert(best);
        }
      } else if (!this.symbols && this.glideAllowed && Lexicon.ready) {
        const candidates = Lexicon.engine.recognize(this.points);
        this.choices = candidates.slice(0,3).map((c: Candidate) => this.shifted ? c.word[0].toUpperCase()+c.word.slice(1) : c.word);
        if (candidates.length > 0 && candidates[0].plausible) {
          this.status = 'Glide and lift to enter a word'; Session.word(this.choices[0]);this.shifted=false;
        }
        else { this.choices = []; this.status = 'No confident match — try a clearer glide'; }
      }
      this.points=[]; this.gestureGeneration = -1;
    }
    this.paint();
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
    if(this.sliver) {
      this.gripHandle()
    } else {
    Column({ space: this.compact ? 4 : 6 }) {
      Row({ space: 6 }) {
        this.gripHandle()
        Row({ space: 4 }) {
          if(this.choices.length===0) {
            Text(this.status==='Glide and lift to enter a word' ? 'English' : this.status)
              .fontSize(this.compact ? 22 : 24).fontColor('#BBC4C7').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').textAlign(TextAlign.Center)
          }
          ForEach(this.choices, (word: string,index: number) => {
            Button(word).layoutWeight(1).height(this.compact ? 48 : 56).fontSize(this.compact ? 22 : 24).borderRadius(10)
              .backgroundColor(index===0 ? '#35473D' : '#1C2226').fontColor('#F1F0EB')
              .enabled(this.canReplace).onClick(() => {
                if(this.glideAllowed && this.canReplace) { Session.alternative(word); }
              })
          })
        }.layoutWeight(1).height(this.compact ? 48 : 56)
        Button(this.docked ? 'Float' : 'Dock').height(this.compact ? 48 : 56).width(84).fontSize(20)
          .backgroundColor('#293238').fontColor('#F1F0EB').borderRadius(10)
          .onClick(() => { this.sizeMenuVisible=!this.sizeMenuVisible; }).id('foldae-dock')

      }.width('100%')
      Canvas(this.canvas).width('100%').layoutWeight(1)
        .onReady(() => { this.paint(); })
        .onAreaChange(() => { this.clear();this.paint(); })
        .onTouch((event: TouchEvent) => { this.touch(event); })
      Row({ space: 6 }) {
        Button(this.symbols ? 'ABC' : '?123').width(76).height(this.compact ? 48 : 56).fontSize(20)
          .backgroundColor('#293238').fontColor('#F1F0EB').borderRadius(10)
          .onClick(() => { this.clear();this.symbols=!this.symbols;this.paint(); })
        Button(',').width(52).height(this.compact ? 48 : 56).fontSize(28).backgroundColor('#293238').fontColor('#F1F0EB').borderRadius(10)
          .onClick(() => { this.clear();Session.insert(','); })
        Button('English (US)').layoutWeight(1).height(this.compact ? 48 : 56).fontSize(20).backgroundColor('#343D43').fontColor('#F1F0EB').borderRadius(10)
          .onClick(() => { this.clear();Session.insert(' '); })
        Button('.').width(52).height(this.compact ? 48 : 56).fontSize(28).backgroundColor('#293238').fontColor('#F1F0EB').borderRadius(10)
          .onClick(() => { this.clear();Session.insert('.'); })
        Button('↵').width(76).height(this.compact ? 48 : 56).fontSize(30).backgroundColor('#A8C3B1').fontColor('#18251D').borderRadius(10)
          .onClick(() => { this.clear();Session.insert('\n'); })
      }.width('100%')
    }.width('100%').height('100%').padding(this.compact ? 8 : 12).backgroundColor('#1C2226').borderRadius(18).clip(true)
    if(this.sizeMenuVisible) {
      // Keep the menu inside the IME panel: no secondary window or editor focus request.
      Column({ space: 4 }) {
        Button('Large').onClick(() => { this.sizeMenuVisible=false;FloatingPanel.current?.setSize(PanelSize.Large); })
          .width('100%').height(48).fontSize(22).backgroundColor('#343D43').fontColor('#F1F0EB')
        Button('Compact').onClick(() => { this.sizeMenuVisible=false;FloatingPanel.current?.setSize(PanelSize.Compact); })
          .width('100%').height(48).fontSize(22).backgroundColor('#343D43').fontColor('#F1F0EB')
        Button('Sliver').onClick(() => { this.sizeMenuVisible=false;FloatingPanel.current?.setSize(PanelSize.Sliver); })
          .width('100%').height(48).fontSize(22).backgroundColor('#343D43').fontColor('#F1F0EB')
        Button(this.docked ? 'Float keyboard' : 'Dock keyboard').onClick(() => {
          this.sizeMenuVisible=false;this.clear();FloatingPanel.current?.toggle();
        }).width('100%').height(48).fontSize(22).backgroundColor('#343D43').fontColor('#F1F0EB')
      }.padding(8).width(208).borderRadius(12).backgroundColor('#252E33')
        .margin({ top: this.compact ? 60 : 74, right: this.compact ? 8 : 12 })
    }
    }
    }.width('100%').height('100%')
  }
}
