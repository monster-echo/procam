import { promptAction } from '@kit.ArkUI';
import { AppConstants } from '../common/Constants';
import { ToneOption } from '../common/Types';
import { GridOverlay } from '../components/GridOverlay';
import { AppStore } from '../services/AppStore';
import { ColorCardLibrary } from '../services/ColorCardLibrary';
import { PromptService } from '../services/PromptService';
import { ThemeManager } from '../services/ThemeManager';

interface MonitorParams {
  peerName: string;
}

@Entry
@ComponentV2
struct MonitorPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local peerName: string = 'MatePad Pro 13.2';
  @Local toneId: string = 'original';
  @Local mirror: boolean = false;
  @Local timerSec: number = 0;
  @Local countdown: number = 0;
  @Local shots: number = 3;
  @Local flashHost: boolean = false;
  @Local flashRemote: boolean = false;
  @Local focusVisible: boolean = false;
  @Local focusX: number = 0;
  @Local focusY: number = 0;
  @Local windowWidth: number = 360;

  private countdownTimer: number = -1;
  private focusTimer: number = -1;

  aboutToAppear(): void {
    ThemeManager.applyCameraChrome();
    const params = this.getUIContext().getRouter().getParams() as MonitorParams;
    if (params != null && params.peerName != null) this.peerName = params.peerName;
    const w = AppStorage.get<number>('windowWidthVp');
    if (w !== undefined && w > 0) this.windowWidth = w;
  }

  aboutToDisappear(): void {
    if (this.countdownTimer >= 0) clearInterval(this.countdownTimer);
    if (this.focusTimer >= 0) clearTimeout(this.focusTimer);
  }

  private wide(): boolean {
    return this.windowWidth >= 840;
  }

  private matrix(): number[] {
    return ColorCardLibrary.matrixFor(this.toneId, 0.85);
  }

  private toneName(): string {
    return ColorCardLibrary.byId(this.toneId).name;
  }

  private timerLabel(): string {
    return this.timerSec === 0 ? '即时' : this.timerSec === 3 ? '3s' : '10s';
  }

  private cycleTimer(): void {
    this.timerSec = this.timerSec === 0 ? 3 : this.timerSec === 3 ? 10 : 0;
  }

  private focusAt(x: number, y: number): void {
    this.focusX = x;
    this.focusY = y;
    this.focusVisible = true;
    PromptService.pulse(this.store.settings.hapticEnabled, 16).catch(() => {});
    if (this.focusTimer >= 0) clearTimeout(this.focusTimer);
    this.focusTimer = setTimeout(() => { this.focusVisible = false; }, 1100);
  }

  private fireRemote(): void {
    if (this.countdown > 0) return;
    if (this.timerSec === 0) {
      this.executeShutter();
      return;
    }
    this.countdown = this.timerSec;
    PromptService.pulse(this.store.settings.hapticEnabled, 20).catch(() => {});
    if (this.countdownTimer >= 0) clearInterval(this.countdownTimer);
    this.countdownTimer = setInterval(() => {
      this.countdown -= 1;
      PromptService.pulse(this.store.settings.hapticEnabled, 16).catch(() => {});
      if (this.countdown <= 0) {
        clearInterval(this.countdownTimer);
        this.countdownTimer = -1;
        this.executeShutter();
      }
    }, 1000);
  }

  private executeShutter(): void {
    this.flashHost = true;
    this.flashRemote = true;
    PromptService.shutter(this.store.settings.hapticEnabled).catch(() => {});
    setTimeout(() => {
      this.flashHost = false;
      this.flashRemote = false;
    }, 100);
    this.shots += 1;
    promptAction.showToast({ message: `远端快门已释放 · 已拍 ${this.shots} 张` });
  }

  private connectLabel(): string {
    return this.peerName.length > 0 ? this.peerName : 'MatePad Pro 13.2';
  }

  @Builder
  monitorPreview(host: boolean) {
    Stack({ alignContent: Alignment.Center }) {
      Image($rawfile('demo/scene_gallery.jpg'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .colorFilter(this.matrix())
        .scale({ x: !host && this.mirror ? -1 : 1, y: 1 })

      GridOverlay({
        mode: 'thirds', panRatioX: -0.02, panRatioY: 0, aligned: false, settled: false,
        showGuidance: false, showSubject: false, pose: null, guideColor: '#FFD60A'
      })

      if (this.focusVisible) {
        Row()
          .width(42)
          .height(42)
          .border({ width: 1.4, color: '#FFD60A' })
          .borderRadius(3)
          .position({ x: this.focusX - 21, y: this.focusY - 21 })
      }

      if (this.countdown > 0) {
        Text(`${this.countdown}`)
          .fontSize(64)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFD60A')
          .fontFamily('monospace')
          .width(92)
          .height(92)
          .textAlign(TextAlign.Center)
          .borderRadius(46)
          .backgroundColor('rgba(0,0,0,0.42)')
      }

      Row()
        .width('100%')
        .height('100%')
        .backgroundColor('#000000')
        .opacity(host ? (this.flashHost ? 0.86 : 0) : (this.flashRemote ? 0.86 : 0))

      Row({ space: 5 }) {
        Row().width(5).height(5).borderRadius(3).backgroundColor('#30D158')
        Text(host ? '推流中 28ms' : '遥控端 · 28ms')
          .fontSize(9.5)
          .fontColor('#FAFAFA')
          .fontFamily('monospace')
      }
      .height(20)
      .padding({ left: 7, right: 7 })
      .borderRadius(10)
      .backgroundColor('rgba(10,10,12,0.58)')
      .position({ x: 8, y: 8 })
    }
    .width('100%')
    .aspectRatio(this.wide() ? 0.75 : 1.42)
    .borderRadius(14)
    .clip(true)
    .backgroundColor('#111214')
    .border({ width: 0.5, color: 'rgba(255,255,255,0.14)' })
    .onClick((event: ClickEvent) => {
      this.focusAt(event.x, event.y);
    })
  }

  @Builder
  hostCard() {
    Column({ space: 7 }) {
      Row() {
        Text('主机 · 本机')
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FAFAFA')
        Blank()
        Text(`已拍 ${this.shots}`)
          .fontSize(10)
          .fontColor('rgba(255,255,255,0.52)')
          .fontFamily('monospace')
      }
      .width('100%')
      .padding({ left: 2, right: 2 })
      this.monitorPreview(true)
      Row() {
        Text(`24mm · f/1.6 · ${this.toneName()}`)
          .fontSize(9.5)
          .fontColor('rgba(255,255,255,0.5)')
          .fontFamily('monospace')
        Blank()
        Text('H.265 硬编')
          .fontSize(9)
          .fontColor('rgba(255,255,255,0.36)')
      }
      .width('100%')
      .padding({ left: 2, right: 2 })
    }
    .width('100%')
    .padding(10)
    .borderRadius(18)
    .backgroundColor('#141416')
    .border({ width: 0.5, color: 'rgba(255,255,255,0.10)' })
  }

  @Builder
  remoteCard() {
    Column({ space: 8 }) {
      Row() {
        Text(`副机 · ${this.connectLabel()}`)
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FAFAFA')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Blank()
        Text('点击画面远端对焦')
          .fontSize(9)
          .fontColor('rgba(255,255,255,0.42)')
      }
      .width('100%')
      .padding({ left: 2, right: 2 })

      this.monitorPreview(false)

      Row() {
        ForEach(AppConstants.TONES, (tone: ToneOption) => {
          Text(tone.label)
            .fontSize(11)
            .fontWeight(this.toneId === tone.id ? FontWeight.Medium : FontWeight.Normal)
            .fontColor(this.toneId === tone.id ? '#FFD60A' : 'rgba(255,255,255,0.52)')
            .onClick(() => { this.toneId = tone.id; })
        }, (tone: ToneOption) => tone.id)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)

      Row() {
        Stack() {
          Text(this.mirror ? '镜像开' : '镜像')
            .fontSize(10.5)
            .fontColor(this.mirror ? '#FFD60A' : 'rgba(255,255,255,0.62)')
        }
        .height(42)
        .width(56)
        .borderRadius(21)
        .backgroundColor(this.mirror ? 'rgba(255,214,10,0.14)' : 'rgba(255,255,255,0.08)')
        .onClick(() => { this.mirror = !this.mirror; })

        Stack() {
          Row()
            .width(62)
            .height(62)
            .borderRadius(31)
            .border({ width: 3, color: '#FAFAFA' })
          Row()
            .width(50)
            .height(50)
            .borderRadius(25)
            .backgroundColor(this.countdown > 0 ? '#FFD60A' : '#FAFAFA')
        }
        .width(64)
        .height(64)
        .onClick(() => this.fireRemote())

        Stack() {
          Text(this.timerLabel())
            .fontSize(10.5)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.timerSec > 0 ? '#FFD60A' : 'rgba(255,255,255,0.62)')
        }
        .height(42)
        .width(56)
        .borderRadius(21)
        .backgroundColor(this.timerSec > 0 ? 'rgba(255,214,10,0.14)' : 'rgba(255,255,255,0.08)')
        .onClick(() => this.cycleTimer())
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 8, right: 8 })
    }
    .width('100%')
    .padding(10)
    .borderRadius(18)
    .backgroundColor('#141416')
    .border({ width: 0.5, color: 'rgba(255,255,255,0.10)' })
  }

  build() {
    Column() {
      Row({ space: 10 }) {
        Stack() {
          Image($r('app.media.ic_chevron_left')).width(17).height(17).fillColor('#FAFAFA')
        }
        .width(34)
        .height(34)
        .borderRadius(17)
        .backgroundColor('rgba(255,255,255,0.08)')
        .onClick(() => this.getUIContext().getRouter().back())

        Column({ space: 1 }) {
          Text('双机监看')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FAFAFA')
          Text(`与 ${this.connectLabel()} 协同中 · 端到端 28ms`)
            .fontSize(9.5)
            .fontColor('rgba(255,255,255,0.44)')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Text('断开')
          .fontSize(11)
          .fontColor('rgba(255,255,255,0.62)')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(8)
          .backgroundColor('rgba(255,255,255,0.08)')
          .onClick(() => this.getUIContext().getRouter().back())
      }
      .width('100%')
      .height(52)
      .padding({ left: 14, right: 14 })

      Scroll() {
        if (this.wide()) {
          Row({ space: 16 }) {
            Column() {
              this.hostCard()
            }
            .layoutWeight(1)
            Column() {
              this.remoteCard()
            }
            .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 8, bottom: 20 })
          .constraintSize({ maxWidth: 1100 })
        } else {
          Column({ space: 12 }) {
            this.hostCard()
            this.remoteCard()
            Text('分布式软总线 · 硬件 H.265 · 无 B 帧低延迟编码')
              .fontSize(9.5)
              .fontColor('rgba(255,255,255,0.36)')
              .fontFamily('monospace')
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ top: 2 })
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 4, bottom: 20 })
        }
      }
      .align(Alignment.Top)
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0A0A0A')
  }
}
