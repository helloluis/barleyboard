import { KeySound } from '../ime/KeySound';
import { Session } from '../ime/Session';
import { Lexicon } from '../core/Lexicon';
import { Point, squared, Candidate } from '../core/Glide';
import { FloatingPanel } from '../ime/FloatingPanel';
import { PanelSize } from '../core/PanelPolicy';
import { GripGesture, GripAction } from '../core/GripGesture';
import { GlideTrail, TrailSegment } from '../core/GlideTrail';
import { symbolAt } from '../core/Symbols';

interface ActionControl {
  icon: Resource;
  label: string;
  selected: boolean;
  action: () => void;
}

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
  @StorageLink('keySoundAvailable') soundAvailable: boolean = false;
  @StorageLink('keySoundMuted') soundMuted: boolean = false;
  private pressedKey: string = '';
  @State sizeMenuVisible: boolean = false;
  @State shifted: boolean = false;
  @State symbols: boolean = false;
  @State symbolPage: number = 0;
  @State choices: string[] = [];
  private canvas: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private trailCanvas: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private trail: GlideTrail = new GlideTrail();
  private trailTimer: number = -1;
  private points: Point[] = [];
  private gestureGeneration: number = -1;
  private pointer: number = -1;
  private gripGesture: GripGesture = new GripGesture();

  private clear(): void {
    this.points = []; this.choices = []; this.gestureGeneration = -1;
    this.clearTrail();this.pressedKey='';this.paint();
  }

  aboutToAppear(): void {
    FloatingPanel.current?.observeWindow(this.getUIContext().getWindowName());
    this.getUIContext().getFont().registerFont({familyName:'BarleySerif',familySrc:$rawfile('SourceSerif4-Regular.ttf')});
  }
  aboutToDisappear(): void { this.clear(); }
  private clearTrail(): void {
    if(this.trailTimer>=0) { clearTimeout(this.trailTimer);this.trailTimer=-1; }
    this.trail.clear();this.trailCanvas.clearRect(0,0,this.trailCanvas.width,this.trailCanvas.height);
  }
  private paintTrail(): void {
    const c=this.trailCanvas;c.clearRect(0,0,c.width,c.height);
    if(!this.glideAllowed || this.symbols || this.sliver) { return; }
    const sx=c.width/1000,sy=c.height/390;
    const segments=this.trail.segments(Date.now());
    c.strokeStyle='#A8C3B1';c.lineWidth=vp2px(this.compact ? 18 : 20);c.lineCap='round';c.lineJoin='round';
    segments.forEach((segment: TrailSegment)=>{
      c.globalAlpha=segment.alpha;c.beginPath();c.moveTo(segment.from.x*sx,segment.from.y*sy);
      c.lineTo(segment.to.x*sx,segment.to.y*sy);c.stroke();
    });
    c.globalAlpha=1;
    if(segments.length>0 && this.trailTimer<0) {
      this.trailTimer=setTimeout(()=>{this.trailTimer=-1;this.paintTrail();},33);
    }
  }

  private rounded(x: number,y: number,w: number,h: number,r: number): void {
    const c=this.canvas;
    c.beginPath();c.moveTo(x+r,y);c.lineTo(x+w-r,y);c.quadraticCurveTo(x+w,y,x+w,y+r);
    c.lineTo(x+w,y+h-r);c.quadraticCurveTo(x+w,y+h,x+w-r,y+h);
    c.lineTo(x+r,y+h);c.quadraticCurveTo(x,y+h,x,y+h-r);
    c.lineTo(x,y+r);c.quadraticCurveTo(x,y,x+r,y);c.fill();
  }

  private keyFace(x:number,y:number,w:number,h:number,pressed:boolean,tinted:boolean=false): void {
    const c=this.canvas,edge=vp2px(2);
    c.fillStyle=pressed ? '#11181D' : '#10171B';this.rounded(x,y,w,h,8);
    c.fillStyle=pressed ? '#242E35' : (tinted ? '#414B55' : '#414B51');
    this.rounded(x,y+(pressed ? edge : 0),w,h-edge,8);
    if(!pressed) {
      c.fillStyle=tinted ? '#3C4650' : '#364047';this.rounded(x+1,y+edge,w-2,h-edge*2,7);
    }
  }

  private keyAt(point:Point): string {
    if(point.y>260 && point.x<150) { return 'shift'; }
    if(point.y>260 && point.x>850) { return 'backspace'; }
    let key='',distance=10000;
    Lexicon.engine.keys.forEach((p:Point,letter:string)=>{const d=squared(point,p);if(d<distance){key=letter;distance=d;}});
    return key;
  }
  private pressAction(event:TouchEvent,key:string): void {
    this.pressedKey=event.type===TouchType.Down && event.touches.length<=1 ? key : '';
    this.paint();
  }

  private repaint(): void { this.clear();this.paint(); }
  private modeChanged(): void { this.sizeMenuVisible=false;this.clear();this.gripGesture.cancel();this.paint(); }

  private paint(): void {
    const c = this.canvas;
    c.clearRect(0,0,c.width,c.height);
    const sx=c.width/1000, sy=c.height/390;
    let index=0;
    Lexicon.engine.keys.forEach((point: Point, letter: string) => {
      this.keyFace((point.x-44)*sx,(point.y-44)*sy,88*sx,120*sy,this.pressedKey===letter);
      c.fillStyle='#F1F0EB';c.font=vp2px(this.compact ? 28 : 32).toString()+'px sans-serif';c.textAlign='center';c.textBaseline='middle';
      const label=this.symbols ? symbolAt(letter,this.symbolPage) : (this.shifted ? letter.toUpperCase() : letter);
      c.fillText(label,point.x*sx,(point.y+16)*sy);index++;
    });
    this.keyFace(6*sx,266*sy,138*sx,120*sy,this.pressedKey==='shift',this.symbols ? this.symbolPage===1 : this.shifted);
    c.fillStyle='#F1F0EB';c.font=vp2px(this.compact ? 26 : 30).toString()+'px sans-serif';
    c.fillText(this.symbols ? '⇄' : '⇧',75*sx,326*sy);
    this.keyFace(856*sx,266*sy,138*sx,120*sy,this.pressedKey==='backspace');
    // Backspace uses a centered vector in its semantic button, independent of font baselines.
  }

  @Builder
  actionIcon(control: ActionControl) {
    Button({ type: ButtonType.Normal }) {
      Image(control.icon).width(28).height(28).draggable(false)
    }.width(52).height(this.compact ? 48 : 56).borderRadius(10)
      .backgroundColor(control.selected ? '#35473D' : '#293238')
      .border({ width: control.selected ? 1.5 : 0, color: '#A8C3B1' })
      .accessibilityText(control.label).accessibilitySelected(control.selected)
      .bindTips(control.label, { appearingTime: 600, disappearingTime: 150 })
      .stateStyles({
        normal: { .shadow({radius:0,offsetY:3,color:'#11181D'}).border({width:{top:1,bottom:1},color:{top:'#566169',bottom:'#202A30'}}).borderRadius(10) },
        pressed: { .backgroundColor('#202A31').shadow({radius:0,offsetY:0,color:Color.Transparent}).border({width:{top:2,bottom:0},color:'#11181D'}).borderRadius(10) }
      })
      .onClick(()=>{KeySound.click();control.action();})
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

  private toggleShift(): void {
    if(this.symbols) { this.symbolPage=1-this.symbolPage; }
    else { this.shifted=!this.shifted; }
  }
  private touch(event: TouchEvent): void {
    if (this.dragging || !this.attached || this.canvas.width <= 0 || this.canvas.height <= 0) { return; }
    if (event.type === TouchType.Cancel || event.touches.length > 1) { this.clear();this.paint();return; }
    const touch = event.changedTouches[0];
    if (!touch) { return; }
    const point = new Point(touch.x*1000/this.canvas.width,touch.y*390/this.canvas.height);
    if (event.type === TouchType.Down) {
      this.clear();this.pointer=touch.id;this.gestureGeneration = Session.generation;this.points.push(point);this.pressedKey=this.keyAt(point);this.paint();
    } else if (touch.id!==this.pointer) { return; } else if (this.gestureGeneration === Session.generation && this.points.length > 0) {
      if (this.points.length >= 1024) { this.clear();this.paint();return; }
      if (squared(this.points[this.points.length-1],point)>25) { this.points.push(point); }
    }
    if(event.type===TouchType.Move && this.pressedKey!=='' && this.points.some((p:Point)=>squared(this.points[0],p)>900)) { this.pressedKey='';this.paint(); }
    if(event.type!==TouchType.Up) { this.trail.add(point.x,point.y,Date.now());this.paintTrail(); }
    if (event.type === TouchType.Up && this.points.length > 0) {
      const start = this.points[0];
      const moved = this.points.some((p: Point) => squared(start,p)>900);
      if (!moved && point.y>260 && point.x<150) {
        this.toggleShift();KeySound.click();
      } else if (!moved && point.y>260 && point.x>850) {
        Session.backspace();this.choices=[];KeySound.click();
      } else if (!moved) {
        let best = '';let distance = 10000;
        Lexicon.engine.keys.forEach((p: Point,letter: string) => {
          const d = squared(point,p);if(d<distance) { best=letter;distance=d; }
        });
        if(best) {
          KeySound.click();
          if(this.symbols) { Session.literal(symbolAt(best,this.symbolPage)); }
          else {
            if(this.shifted) { best=best.toUpperCase();this.shifted=false; }
            Session.insert(best);
          }
        }
      } else if (!this.symbols && this.glideAllowed && Lexicon.ready) {
        const candidates = Lexicon.engine.recognize(this.points);
        this.choices = candidates.slice(0,3).map((c: Candidate) => this.shifted ? c.word[0].toUpperCase()+c.word.slice(1) : c.word);
        if (candidates.length > 0 && candidates[0].plausible) {
          this.status = 'Glide and lift to enter a word'; Session.word(this.choices[0]);this.shifted=false;KeySound.click();
        }
        else { this.choices = []; this.status = 'No confident match — try a clearer glide'; }
      }
      this.points=[]; this.gestureGeneration = -1;this.clearTrail();this.pressedKey='';
    }
    if(event.type===TouchType.Up) { this.paint(); }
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
              .stateStyles({
        normal: { .shadow({radius:0,offsetY:3,color:'#11181D'}).border({width:{top:1,bottom:1},color:{top:'#566169',bottom:'#202A30'}}).borderRadius(10) },
        pressed: { .backgroundColor('#202A31').shadow({radius:0,offsetY:0,color:Color.Transparent}).border({width:{top:2,bottom:0},color:'#11181D'}).borderRadius(10) }
      })
              .enabled(this.canReplace).onClick(() => {
                if(this.glideAllowed && this.canReplace) { KeySound.click();Session.alternative(word); }
              })
          })
        }.layoutWeight(1).height(this.compact ? 48 : 56)
        this.actionIcon({icon:$r('app.media.action_controls'),label:'Keyboard controls',selected:this.sizeMenuVisible,action:()=>{
          this.sizeMenuVisible=!this.sizeMenuVisible;
        }})

      }.width('100%')
      Stack() {
        Canvas(this.canvas).width('100%').height('100%')
          .onReady(() => { this.paint(); })
          .onAreaChange(() => { this.clear();this.paint(); })
          .onTouch((event: TouchEvent) => { this.touch(event); })
        // Semantic hit targets over the two canvas-drawn action glyphs.
        Button({ type: ButtonType.Normal }).width('13.8%').height('30.77%')
          .position({ x: '0.6%', y: '68.2%' }).backgroundColor(Color.Transparent)
          .accessibilityText(this.symbols ? 'Next symbol page' : 'Shift')
          .accessibilitySelected(this.symbols ? this.symbolPage===1 : this.shifted)
          .bindTips(this.symbols ? 'Next symbol page' : 'Shift', { appearingTime: 600 })
          .onTouch((e:TouchEvent)=>{this.pressAction(e,'shift');})
          .onClick(()=>{ KeySound.click();this.clear();this.toggleShift();this.paint(); })
        Button({ type: ButtonType.Normal }) {
          Image($r('app.media.action_backspace')).width(this.compact ? 28 : 32).height(this.compact ? 28 : 32).draggable(false)
        }.width('13.8%').height('30.77%').padding(0)
          .position({ x: '85.6%', y: '68.2%' }).backgroundColor(Color.Transparent)
          .accessibilityText('Backspace').bindTips('Backspace', { appearingTime: 600 })
          .onTouch((e:TouchEvent)=>{this.pressAction(e,'backspace');})
          .onClick(()=>{ KeySound.click();this.clear();Session.backspace(); })
        // Component opacity caps overlapping strokes, preventing an opaque knot.
        Canvas(this.trailCanvas).width('100%').height('100%').opacity(0.26)
          .hitTestBehavior(HitTestMode.Transparent).accessibilityLevel('no')
      }.width('100%').layoutWeight(1)
      Row({ space: 6 }) {
        Button(this.symbols ? 'ABC' : '123',{type:ButtonType.Normal})
          .width(52).height(this.compact ? 48 : 56).fontSize(this.compact ? 23 : 25).fontFamily('BarleySerif').padding(0)
          .backgroundColor('#414653').fontColor('#F1F0EB').borderRadius(10)
          .accessibilityText(this.symbols ? 'Switch to letters' : 'Switch to numbers and punctuation')
          .bindTips(this.symbols ? 'Letter keys' : 'Number and symbol keys',{appearingTime:600})
          .stateStyles({
        normal: { .shadow({radius:0,offsetY:3,color:'#11181D'}).border({width:{top:1,bottom:1},color:{top:'#566169',bottom:'#202A30'}}).borderRadius(10) },
        pressed: { .backgroundColor('#202A31').shadow({radius:0,offsetY:0,color:Color.Transparent}).border({width:{top:2,bottom:0},color:'#11181D'}).borderRadius(10) }
      })
          .onClick(()=>{KeySound.click();this.clear();this.symbols=!this.symbols;this.symbolPage=0;this.shifted=false;this.paint();})
        Button(this.symbols ? '⇥' : ',',{type:ButtonType.Normal}).width(52).height(this.compact ? 48 : 56).fontSize(28).backgroundColor('#293238').fontColor('#F1F0EB').borderRadius(10)
          .accessibilityText(this.symbols ? 'Tab key' : 'Comma')
          .bindTips(this.symbols ? 'Tab — terminal completion' : 'Comma', { appearingTime: 600 })
          .stateStyles({
        normal: { .shadow({radius:0,offsetY:3,color:'#11181D'}).border({width:{top:1,bottom:1},color:{top:'#566169',bottom:'#202A30'}}).borderRadius(10) },
        pressed: { .backgroundColor('#202A31').shadow({radius:0,offsetY:0,color:Color.Transparent}).border({width:{top:2,bottom:0},color:'#11181D'}).borderRadius(10) }
      })
          .onClick(() => { KeySound.click();this.clear();if(this.symbols) { Session.tab(); } else { Session.insert(','); } })
        Button({ type: ButtonType.Normal }) {
          Image($r('app.media.action_space')).width(32).height(32).draggable(false)
        }.layoutWeight(1).height(this.compact ? 48 : 56).backgroundColor('#343D43').borderRadius(10)
          .accessibilityText('Space').bindTips('Space', { appearingTime: 600 })
          .stateStyles({
        normal: { .shadow({radius:0,offsetY:3,color:'#11181D'}).border({width:{top:1,bottom:1},color:{top:'#566169',bottom:'#202A30'}}).borderRadius(10) },
        pressed: { .backgroundColor('#202A31').shadow({radius:0,offsetY:0,color:Color.Transparent}).border({width:{top:2,bottom:0},color:'#11181D'}).borderRadius(10) }
      })
          .onClick(() => { KeySound.click();this.clear();Session.insert(' '); })
        Button('.',{type:ButtonType.Normal}).width(52).height(this.compact ? 48 : 56).fontSize(28).backgroundColor('#293238').fontColor('#F1F0EB').borderRadius(10)
          .stateStyles({
        normal: { .shadow({radius:0,offsetY:3,color:'#11181D'}).border({width:{top:1,bottom:1},color:{top:'#566169',bottom:'#202A30'}}).borderRadius(10) },
        pressed: { .backgroundColor('#202A31').shadow({radius:0,offsetY:0,color:Color.Transparent}).border({width:{top:2,bottom:0},color:'#11181D'}).borderRadius(10) }
      })
          .onClick(() => { KeySound.click();this.clear();if(this.symbols) { Session.literal('.'); } else { Session.insert('.'); } })
        this.actionIcon({icon:$r('app.media.action_enter'),label:'Enter',selected:false,action:()=>{ this.clear();Session.insert('\n'); }})
      }.width('100%')
    }.width('100%').height('100%').padding(this.compact ? 8 : 12).backgroundColor('#1C2226').borderRadius(18).clip(true)
    if(this.sizeMenuVisible) {
      // Keep the menu inside the IME panel: no secondary window or editor focus request.
      Row({ space: 6 }) {
        this.actionIcon({icon:$r('app.media.action_large'),label:'Large keyboard',selected:!this.compact,action:()=>{ this.sizeMenuVisible=false;FloatingPanel.current?.setSize(PanelSize.Large); }})
        this.actionIcon({icon:$r('app.media.action_compact'),label:'Compact keyboard',selected:this.compact,action:()=>{ this.sizeMenuVisible=false;FloatingPanel.current?.setSize(PanelSize.Compact); }})
        this.actionIcon({icon:$r('app.media.action_sliver'),label:'Sliver keyboard',selected:false,action:()=>{ this.sizeMenuVisible=false;FloatingPanel.current?.setSize(PanelSize.Sliver); }})
        this.actionIcon({icon:$r('app.media.action_close'),label:'Close keyboard',selected:false,action:()=>{
          this.sizeMenuVisible=false;this.clear();
          FloatingPanel.current?.close();Session.close();
        }})
        this.actionIcon({icon:this.soundMuted ? $r('app.media.action_muted') : $r('app.media.action_sound'),label:
          this.soundAvailable ? (this.soundMuted ? 'Enable key clicks' : 'Mute key clicks') : 'Key clicks unavailable — Full mode required',selected:!this.soundMuted,action:()=>{KeySound.toggle();}})
        this.actionIcon({icon:this.docked ? $r('app.media.action_float') : $r('app.media.action_dock'),label:
          this.docked ? 'Float keyboard' : 'Dock keyboard',selected:this.docked,action:()=>{
          this.sizeMenuVisible=false;this.clear();FloatingPanel.current?.toggle();
        }})
      }.padding(8).borderRadius(12).backgroundColor('#252E33')
        .margin({ top: this.compact ? 58 : 74, right: this.compact ? 8 : 12 })
    }
    }
    }.width('100%').height('100%')
  }
}
