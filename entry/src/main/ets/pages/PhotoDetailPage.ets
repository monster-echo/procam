import { common } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';
import { promptAction } from '@kit.ArkUI';
import { Formatters } from '../common/Formatters';
import { PhotoRecord, VerifyResult } from '../common/Types';
import { HdsRow, NavHeaderBar } from '../components/Hds';
import { AppStore } from '../services/AppStore';
import { CaptureService } from '../services/CaptureService';
import { ThemeManager } from '../services/ThemeManager';
import { WatermarkService } from '../services/WatermarkService';

interface PhotoDetailParams {
  photoId: string;
}

@Entry
@ComponentV2
struct PhotoDetailPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local photo: PhotoRecord | null = null;
  @Local verify: VerifyResult | null = null;
  @Local verifying: boolean = false;
  @Local windowWidth: number = 360;

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    const w = AppStorage.get<number>('windowWidthVp');
    if (w !== undefined && w > 0) this.windowWidth = w;
    const params = this.getUIContext().getRouter().getParams() as PhotoDetailParams;
    if (params != null && params.photoId != null) {
      this.photo = this.store.photoById(params.photoId);
    }
    if (this.photo == null && this.store.photos.length > 0) {
      this.photo = this.store.photos[0];
    }
    this.runVerify();
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
    if (this.photo != null) {
      this.photo = this.store.photoById(this.photo.id);
    }
  }

  private async runVerify(): Promise<void> {
    if (this.photo == null) return;
    this.verifying = true;
    this.verify = await WatermarkService.verify(this.photo);
    this.verifying = false;
  }

  private statusColor(): string {
    if (this.verify == null) return 'rgba(255,255,255,0.5)';
    return this.verify.status === 'VALID' ? '#30D158' : this.verify.status === 'NO_SIGNATURE' ? '#8CFFFFFF' : '#FF3B30';
  }

  private statusIcon(): Resource {
    if (this.verify == null) return $r('app.media.ic_info');
    return this.verify.status === 'VALID' ? $r('app.media.ic_verify') : this.verify.status === 'NO_SIGNATURE' ? $r('app.media.ic_info') : $r('app.media.ic_warning');
  }

  private async saveToGallery(): Promise<void> {
    if (this.photo == null || this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const ok = await CaptureService.saveToGallery(ctx, this.photo);
    promptAction.showToast({ message: ok ? '已保存到系统图库' : '保存已取消或当前设备不支持' });
  }

  private async share(): Promise<void> {
    if (this.photo == null || this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const ok = await CaptureService.saveToGallery(ctx, this.photo);
    promptAction.showToast({ message: ok ? '已保存到系统图库，可在图库中分享' : '请先在系统图库中保存后再分享' });
  }

  private confirmDelete(): void {
    if (this.photo == null) return;
    const id = this.photo.id;
    promptAction.showDialog({
      title: '删除这张照片？',
      message: '仅从 ProCam 本地相册移除，已保存到系统图库的副本不受影响。',
      buttons: [
        { text: '取消', color: '#71717A' },
        { text: '删除', color: '#FF3B30' }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.store.deletePhoto(id).then(() => {
          this.getUIContext().getRouter().back();
        });
      }
    }).catch(() => {});
  }

  private toggleFavorite(): void {
    if (this.photo == null) return;
    this.store.toggleFavorite(this.photo.id).then(() => {
      if (this.photo != null) this.photo = this.store.photoById(this.photo.id);
    });
  }

  @Builder
  metaRow(label: string, value: string, mono: boolean = false) {
    Row({ space: 10 }) {
      Text(label)
        .fontSize(12)
        .fontColor($r('app.color.text_tertiary'))
        .width(82)
      Text(value)
        .fontSize(12.5)
        .fontColor($r('app.color.text_primary'))
        .fontFamily(mono ? 'monospace' : 'HarmonyOS Sans')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .constraintSize({ minHeight: 30 })
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '成片详情',
        subtitle: this.photo != null ? `${Formatters.fullDate(this.photo.createdAt)} · ${Formatters.shortTime(this.photo.createdAt)}` : '',
        rightLabel: '验真',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => {
          this.getUIContext().getRouter().pushUrl({ url: 'pages/VerifyPage', params: { photoId: this.photo != null ? this.photo.id : '' } });
        }
      })

      if (this.photo == null) {
        Column({ space: 8 }) {
          Text('照片不存在或已被删除').fontSize(14).fontColor($r('app.color.text_secondary'))
          Text('返回相册').fontSize(12.5).fontColor($r('app.color.accent_amber')).onClick(() => this.getUIContext().getRouter().back())
        }
        .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Stack({ alignContent: Alignment.BottomStart }) {
              Image(fileUri.getUriFromPath(this.photo!.filePath))
                .width('100%')
                .aspectRatio(0.75)
                .objectFit(ImageFit.Cover)
                .borderRadius(16)
              Row()
                .width('100%')
                .height('30%')
                .linearGradient({ angle: 180, colors: [['rgba(0,0,0,0)', 0], ['rgba(0,0,0,0.55)', 1]] })
                .borderRadius({ bottomLeft: 16, bottomRight: 16 })
              Row({ space: 6 }) {
                Text(this.photo!.watermarkVisible ? '工程水印' : this.photo!.toneName)
                  .fontSize(10.5)
                  .fontColor('#FFD60A')
                Text('·').fontSize(10.5).fontColor('rgba(255,255,255,0.4)')
                Text(`${this.photo!.compositionScore} 分构图`)
                  .fontSize(10.5)
                  .fontColor('rgba(255,255,255,0.72)')
              }
              .padding({ left: 12, right: 12, bottom: 10 })
            }
            .width('100%')
            .borderRadius(16)
            .clip(true)

            Row({ space: 10 }) {
              Column({ space: 3 }) {
                Text(this.photo!.projectName)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                Text(this.photo!.partName)
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Column({ space: 2 }) {
                Text(this.verify != null ? this.verify!.title : '校验中…')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.statusColor())
                Text(this.photo!.tamperProof != null ? this.photo!.tamperProof!.shortCode : '未签名')
                  .fontSize(9.5)
                  .fontColor($r('app.color.text_tertiary'))
                  .fontFamily('monospace')
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            .padding(14)
            .borderRadius(14)
            .backgroundColor($r('app.color.bg_card'))

            Column({ space: 6 }) {
              this.metaRow('拍摄时间', Formatters.dateTime(this.photo!.createdAt))
              this.metaRow('拍摄模式', this.photo!.mode === 'watermark' ? '工程水印' : this.photo!.mode === 'pose' ? '姿势构图' : this.photo!.mode === 'color' ? 'XMAGE 色卡' : this.photo!.mode === 'pro' ? '专业模式' : 'AI 构图')
              this.metaRow('风格色卡', this.photo!.toneName)
              this.metaRow('分辨率', `${this.photo!.width} × ${this.photo!.height}`)
              this.metaRow('构图评分', `${this.photo!.compositionScore} 分`)
              if (this.photo!.tamperProof != null) {
                this.metaRow('签名类型', WatermarkService.signatureLabel(this.photo!.tamperProof!.signatureType), true)
                this.metaRow('公钥指纹', this.photo!.tamperProof!.publicKeyFingerprint, true)
                this.metaRow('时间来源', this.photo!.tamperProof!.timeSource === 'NETWORK' ? '网络校准时间' : '系统本地时间')
                this.metaRow('定位来源', this.photo!.tamperProof!.locationSource === 'GPS' ? 'GPS 定位' : this.photo!.tamperProof!.locationSource === 'MANUAL' ? '项目手填地址' : '无定位')
              }
            }
            .width('100%')
            .padding(14)
            .borderRadius(14)
            .backgroundColor($r('app.color.bg_card'))

            if (this.photo!.tamperProof != null) {
              Row({ space: 14 }) {
                QRCode(WatermarkService.qrPayload(this.photo!.tamperProof!))
                  .width(88)
                  .height(88)
                  .color('#111111')
                  .backgroundColor('#FAFAFA')
                Column({ space: 5 }) {
                  Text(this.verify != null ? this.verify!.title : '正在校验')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.statusColor())
                  Text(this.verify != null ? this.verify!.detail : '')
                    .fontSize(10.5)
                    .lineHeight(16)
                    .fontColor($r('app.color.text_secondary'))
                    .maxLines(4)
                  Text(`SHA-256 ${this.photo!.tamperProof!.imageSha256.substring(0, 20)}…`)
                    .fontSize(9)
                    .fontColor($r('app.color.text_tertiary'))
                    .fontFamily('monospace')
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding(14)
              .borderRadius(14)
              .backgroundColor($r('app.color.bg_card'))
              .border({ width: 0.5, color: $r('app.color.border_subtle') })
            } else {
              Row({ space: 10 }) {
                Image($r('app.media.ic_info')).width(20).height(20).fillColor($r('app.color.text_tertiary'))
                Text('这张照片未启用防伪水印，没有 HUKS 签名可校验。')
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)
              }
              .width('100%')
              .padding(14)
              .borderRadius(14)
              .backgroundColor($r('app.color.bg_card'))
            }

            Row({ space: 10 }) {
              Button(this.photo!.favorite ? '已收藏' : '收藏')
                .layoutWeight(1)
                .height(42)
                .fontSize(12.5)
                .fontColor(this.photo!.favorite ? '#FFD60A' : $r('app.color.text_primary'))
                .backgroundColor($r('app.color.fill_subtle'))
                .borderRadius(10)
                .onClick(() => this.toggleFavorite())
              Button('保存到图库')
                .layoutWeight(1)
                .height(42)
                .fontSize(12.5)
                .fontColor($r('app.color.text_primary'))
                .backgroundColor($r('app.color.fill_subtle'))
                .borderRadius(10)
                .onClick(() => { this.saveToGallery().catch(() => {}); })
              Button('删除')
                .layoutWeight(1)
                .height(42)
                .fontSize(12.5)
                .fontColor($r('app.color.danger'))
                .backgroundColor($r('app.color.fill_subtle'))
                .borderRadius(10)
                .onClick(() => this.confirmDelete())
            }
            .width('100%')
            .padding({ bottom: 24 })
          }
          .width('100%')
          .constraintSize({ maxWidth: this.windowWidth >= 840 ? 760 : 10000 })
          .padding({ left: 16, right: 16, top: 4 })
        }
      .align(Alignment.Top)
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_primary'))
  }
}
