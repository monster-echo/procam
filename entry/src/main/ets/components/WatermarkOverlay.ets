import { ProjectRecord, WatermarkTemplate } from '../common/Types';

@ComponentV2
export struct WatermarkOverlay {
  @Param template: WatermarkTemplate = AppStoreTemplate.fallback();
  @Param project: ProjectRecord = AppStoreProject.fallback();
  @Param timeText: string = '';
  @Param coordinateText: string = '';
  @Param address: string = '';
  @Param shortCode: string = 'PC-——-——';
  @Param signed: boolean = true;
  @Param visible: boolean = true;
  @Param qrPayload: string = 'procam://verify';
  @Param compact: boolean = false;

  private alignTo(): Alignment {
    if (this.template.position === 'TOP_LEFT') return Alignment.TopStart;
    if (this.template.position === 'TOP_RIGHT') return Alignment.TopEnd;
    if (this.template.position === 'BOTTOM_RIGHT') return Alignment.BottomEnd;
    return Alignment.BottomStart;
  }

  private isLight(): boolean {
    return this.template.style === 'MINIMAL_WHITE' || this.template.style === 'NOTE_PAPER';
  }

  private cardBg(): string {
    if (this.template.style === 'MINIMAL_WHITE') return 'rgba(250,250,250,0.90)';
    if (this.template.style === 'NOTE_PAPER') return 'rgba(248,244,232,0.94)';
    if (this.template.style === 'SUPERVISOR_RED') return 'rgba(38,12,14,0.82)';
    if (this.template.style === 'GRID_AMBER') return 'rgba(32,26,8,0.82)';
    if (this.template.style === 'DATA_STRIP') return 'rgba(8,10,12,0.84)';
    if (this.template.style === 'FILM_FRAME') return 'rgba(14,14,14,0.72)';
    return 'rgba(8,8,10,0.78)';
  }

  private accentColor(): string {
    if (this.template.style === 'SUPERVISOR_RED') return '#FF3B30';
    if (this.template.style === 'MINIMAL_WHITE' || this.template.style === 'NOTE_PAPER') return 'rgba(24,24,27,0.32)';
    return '#FFD60A';
  }

  private primaryColor(): string {
    return this.isLight() ? '#18181B' : '#FAFAFA';
  }

  private secondaryColor(): string {
    return this.isLight() ? 'rgba(24,24,27,0.62)' : 'rgba(255,255,255,0.62)';
  }

  private metaLine(): string {
    const bits: string[] = [];
    if (this.template.showWeather) bits.push(this.project.weather);
    if (this.template.showAltitude) bits.push(`${this.project.altitude}m`);
    if (this.template.showPhotographer && this.project.photographer.length > 0) bits.push(this.project.photographer);
    return bits.join(' · ');
  }

  @Builder
  textBlock() {
    Column({ space: 2 }) {
      Text(this.timeText)
        .fontSize(this.compact ? 9.5 : 10.5)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.primaryColor())
        .fontFamily('monospace')
        .maxLines(1)

      Text(`${this.coordinateText} · ${this.project.name}`)
        .fontSize(this.compact ? 8.5 : 9.5)
        .fontColor(this.secondaryColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.project.partName)
        .fontSize(this.compact ? 8.5 : 9.5)
        .fontColor(this.secondaryColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: 5 }) {
        Text(this.signed ? `HUKS #${this.shortCode}` : '未启用防伪签名')
          .fontSize(this.compact ? 8 : 9)
          .fontColor(this.signed ? this.accentColor() : this.secondaryColor())
          .fontFamily('monospace')
          .maxLines(1)
        if (this.metaLine().length > 0) {
          Text(this.metaLine())
            .fontSize(this.compact ? 7.5 : 8.5)
            .fontColor(this.secondaryColor())
            .maxLines(1)
        }
      }
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    if (this.visible) {
      Stack({ alignContent: this.alignTo() }) {
        if (this.template.style === 'PURE_TIME') {
          Text(this.timeText)
            .fontSize(10)
            .fontColor('#FAFAFA')
            .fontFamily('monospace')
            .padding({ left: 6, right: 6, top: 3, bottom: 3 })
            .backgroundColor('rgba(0,0,0,0.42)')
            .borderRadius(4)
        } else {
          Row({ space: 8 }) {
            this.textBlock()
            if (this.signed) {
              Column() {
                QRCode(this.qrPayload)
                  .width(this.compact ? 38 : 46)
                  .height(this.compact ? 38 : 46)
                  .color('#111111')
                  .backgroundColor('#FAFAFA')
              }
              .padding(3)
              .backgroundColor('#FAFAFA')
              .borderRadius(4)
            }
          }
          .padding({ left: 9, right: 9, top: 7, bottom: 7 })
          .backgroundColor(this.cardBg())
          .backdropBlur(8)
          .borderRadius(this.template.style === 'DATA_STRIP' ? 5 : 8)
          .border({
            width: { left: 2 },
            color: { left: this.accentColor() }
          })
          .constraintSize({ maxWidth: '86%' })
          .opacity(this.template.opacity)
        }
      }
      .width('100%')
      .height('100%')
      .padding(12)
      .hitTestBehavior(HitTestMode.None)
    }
  }
}

class AppStoreTemplate {
  static fallback(): WatermarkTemplate {
    return {
      id: 'wm_classic_blue', name: '工程蓝底', style: 'CLASSIC_BLUE', position: 'BOTTOM_LEFT',
      opacity: 0.92, showWeather: true, showAltitude: true, showPhotographer: true,
      showNote: true, enableTamperProof: true, isProOnly: false
    };
  }
}

class AppStoreProject {
  static fallback(): ProjectRecord {
    return {
      id: 'proj_jinjiang', name: '锦江三期B2', partName: '主体结构 · 12F 梁板',
      address: '成都市锦江区三圣乡 · 锦江三期 B2 地块', latitude: 30.5731, longitude: 104.0612,
      note: '', photographer: '王工', weather: '多云 18℃', altitude: 498, active: true, createdAt: 0
    };
  }
}
