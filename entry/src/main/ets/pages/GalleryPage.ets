import { fileUri } from '@kit.CoreFileKit';
import { AppConstants } from '../common/Constants';
import { Formatters } from '../common/Formatters';
import { PhotoRecord } from '../common/Types';
import { EmptyHint, NavHeaderBar } from '../components/Hds';
import { AppStore } from '../services/AppStore';
import { ThemeManager } from '../services/ThemeManager';

@Entry
@ComponentV2
struct GalleryPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local query: string = '';
  @Local segment: number = 0;
  @Local windowWidth: number = 360;

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    const w = AppStorage.get<number>('windowWidthVp');
    if (w !== undefined && w > 0) this.windowWidth = w;
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private columns(): number {
    if (this.windowWidth >= 1200) return 5;
    if (this.windowWidth >= 840) return 4;
    return 3;
  }

  private columnsTemplate(): string {
    const n = this.columns();
    let out = '1fr';
    for (let i = 1; i < n; i++) out += ' 1fr';
    return out;
  }

  private filtered(): PhotoRecord[] {
    const q = this.query.trim().toLowerCase();
    return this.store.photos.filter((p: PhotoRecord) => {
      if (this.segment === 1 && p.tamperProof == null) return false;
      if (this.segment === 2 && !p.favorite) return false;
      if (q.length > 0) {
        const code = p.tamperProof != null ? p.tamperProof.shortCode.toLowerCase() : '';
        if (p.projectName.toLowerCase().indexOf(q) < 0 && p.partName.toLowerCase().indexOf(q) < 0 &&
          code.indexOf(q) < 0 && p.toneName.toLowerCase().indexOf(q) < 0) {
          return false;
        }
      }
      return true;
    });
  }

  private uriOf(photo: PhotoRecord): string {
    return fileUri.getUriFromPath(photo.filePath);
  }

  private openPhoto(photo: PhotoRecord): void {
    this.getUIContext().getRouter().pushUrl({ url: 'pages/PhotoDetailPage', params: { photoId: photo.id } });
  }

  private segmentLabel(index: number): string {
    return index === 0 ? '全部' : index === 1 ? '水印照' : '收藏';
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '相册',
        subtitle: `${this.store.photos.length} 张成片 · ${this.store.watermarkCount()} 张带防伪签名`,
        rightLabel: '验真',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => this.getUIContext().getRouter().pushUrl({ url: 'pages/VerifyPage' })
      })

      if (this.windowWidth >= 840) {
        Column() {
          this.content()
        }
        .width('100%')
        .layoutWeight(1)
        .constraintSize({ maxWidth: 1100 })
      } else {
        this.content()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_primary'))
  }

  @Builder
  content() {
    Column() {
      Search({ value: this.query, placeholder: '搜索项目、部位或校验码' })
        .height(40)
        .borderRadius(20)
        .backgroundColor($r('app.color.fill_subtle'))
        .placeholderColor($r('app.color.text_tertiary'))
        .fontColor($r('app.color.text_primary'))
        .margin({ left: 16, right: 16, top: 4 })
        .onChange((value: string) => { this.query = value; })

      Row() {
        ForEach([0, 1, 2], (idx: number) => {
          Text(this.segmentLabel(idx))
            .fontSize(12.5)
            .fontWeight(this.segment === idx ? FontWeight.Medium : FontWeight.Normal)
            .fontColor(this.segment === idx ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(28)
            .borderRadius(14)
            .backgroundColor(this.segment === idx ? $r('app.color.bg_card') : Color.Transparent)
            .onClick(() => { this.segment = idx; })
        }, (idx: number) => `${idx}`)
      }
      .width('100%')
      .height(34)
      .padding(3)
      .borderRadius(17)
      .backgroundColor($r('app.color.fill_subtle'))
      .margin({ left: 16, right: 16, top: 10 })

      Row() {
        Text('按拍摄时间倒序')
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
        Blank()
        Text(`${this.filtered().length} 张`)
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
          .fontFamily('monospace')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 12, bottom: 6 })

      if (this.filtered().length === 0) {
        EmptyHint({
          title: this.store.photos.length === 0 ? '还没有成片' : '没有匹配的照片',
          detail: this.store.photos.length === 0 ? '回到取景器按下快门，或恢复演示成片体验完整流程' : '试试其它关键词或筛选条件',
          action: this.store.photos.length === 0 ? '恢复演示成片' : '',
          onAction: () => {
            this.store.restoreDemoPhotos().catch(() => {});
          }
        })
      } else {
        Grid() {
          ForEach(this.filtered(), (photo: PhotoRecord) => {
            GridItem() {
              Stack({ alignContent: Alignment.BottomStart }) {
                Image(this.uriOf(photo))
                  .width('100%')
                  .height('100%')
                  .objectFit(ImageFit.Cover)
                Row()
                  .width('100%')
                  .height('42%')
                  .linearGradient({ angle: 180, colors: [['rgba(0,0,0,0)', 0], ['rgba(0,0,0,0.62)', 1]] })
                Column({ space: 2 }) {
                  Text(photo.tamperProof != null ? `HUKS #${photo.tamperProof.shortCode.substring(3)}` : photo.toneName)
                    .fontSize(8.5)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(photo.tamperProof != null ? '#FFD60A' : 'rgba(255,255,255,0.72)')
                    .fontFamily('monospace')
                    .maxLines(1)
                  Text(Formatters.shortTime(photo.createdAt))
                    .fontSize(8)
                    .fontColor('rgba(255,255,255,0.58)')
                    .fontFamily('monospace')
                }
                .padding({ left: 6, right: 6, bottom: 5 })
                .alignItems(HorizontalAlign.Start)

                if (photo.favorite) {
                  Image($r('app.media.ic_star'))
                    .width(12)
                    .height(12)
                    .fillColor('#FFD60A')
                    .position({ x: 6, y: 6 })
                }
              }
              .width('100%')
              .aspectRatio(0.78)
              .borderRadius(10)
              .clip(true)
              .backgroundColor($r('app.color.bg_elevated'))
              .border({ width: 0.5, color: $r('app.color.border_subtle') })
              .onClick(() => this.openPhoto(photo))
            }
          }, (photo: PhotoRecord) => photo.id)
        }
        .columnsTemplate(this.columnsTemplate())
        .columnsGap(6)
        .rowsGap(6)
        .padding({ left: 16, right: 16, bottom: 24 })
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
  }
}
