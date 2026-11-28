import { common } from '@kit.AbilityKit';
import { fileUri, fileIo as fs } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { promptAction } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Formatters } from '../common/Formatters';
import { PhotoRecord, VerifyResult } from '../common/Types';
import { NavHeaderBar } from '../components/Hds';
import { AppStore } from '../services/AppStore';
import { HuksSigner } from '../services/HuksSigner';
import { ThemeManager } from '../services/ThemeManager';
import { WatermarkService } from '../services/WatermarkService';

interface VerifyParams {
  mode: string;
  photoId: string;
}

@Entry
@ComponentV2
struct VerifyPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local selected: PhotoRecord | null = null;
  @Local result: VerifyResult | null = null;
  @Local busy: boolean = false;
  @Local importing: boolean = false;

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    const params = this.getUIContext().getRouter().getParams() as VerifyParams;
    if (params != null && params.photoId != null && params.photoId.length > 0) {
      this.selected = this.store.photoById(params.photoId);
    }
    if (this.selected == null) {
      const signed = this.store.photos.filter((p: PhotoRecord) => p.tamperProof != null);
      if (signed.length > 0) this.selected = signed[0];
    }
    this.runVerify();
    if (params != null && params.mode === 'import') {
      setTimeout(() => { this.importPhoto().catch(() => {}); }, 320);
    }
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private async runVerify(): Promise<void> {
    if (this.selected == null) return;
    this.busy = true;
    this.result = await WatermarkService.verify(this.selected);
    this.busy = false;
  }

  private async selectPhoto(photo: PhotoRecord): Promise<void> {
    this.selected = photo;
    await this.runVerify();
  }

  private resultColor(): string {
    if (this.result == null) return 'rgba(255,255,255,0.5)';
    if (this.result.status === 'VALID') return '#30D158';
    if (this.result.status === 'NO_SIGNATURE') return '#FFD60A';
    return '#FF3B30';
  }

  private async makeTampered(photo: PhotoRecord): Promise<void> {
    if (this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      const info = fs.statSync(photo.filePath);
      const buffer = new ArrayBuffer(info.size);
      const src = fs.openSync(photo.filePath, fs.OpenMode.READ_ONLY);
      fs.readSync(src.fd, buffer);
      fs.closeSync(src.fd);
      const bytes = new Uint8Array(buffer);
      if (bytes.length > 120) {
        bytes[Math.floor(bytes.length * 0.62)] = (bytes[Math.floor(bytes.length * 0.62)] + 7) & 0xff;
      }
      const tempPath = `${ctx.cacheDir}/procam_tampered_${Date.now()}.jpg`;
      const out = fs.openSync(tempPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(out.fd, buffer);
      fs.closeSync(out.fd);
      const fake = JSON.parse(JSON.stringify(photo)) as PhotoRecord;
      fake.id = 'temp_tampered';
      fake.filePath = tempPath;
      this.selected = fake;
      this.result = await WatermarkService.verify(fake);
      fs.unlinkSync(tempPath);
    } catch (e) {
      hilog.warn(0x0001, 'ProCamVerify', 'tamper simulation failed: %{public}s', JSON.stringify(e));
      promptAction.showToast({ message: '模拟失败，请重试' });
    }
  }

  private async importPhoto(): Promise<void> {
    if (this.getUIContext().getHostContext() == null) return;
    this.importing = true;
    try {
      const picker = new photoAccessHelper.PhotoViewPicker();
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const picked = await picker.select(options);
      if (picked.photoUris.length === 0) {
        this.importing = false;
        return;
      }
      const uri = picked.photoUris[0];
      const hash = await HuksSigner.sha256File(uri);
      let match: PhotoRecord | null = null;
      for (let i = 0; i < this.store.photos.length; i++) {
        const p = this.store.photos[i];
        if (p.tamperProof != null && p.tamperProof.imageSha256.toUpperCase() === hash.toUpperCase()) {
          match = p;
          break;
        }
      }
      if (match != null) {
        this.selected = match;
        await this.runVerify();
        promptAction.showToast({ message: '已匹配到 ProCam 签名记录' });
      } else {
        this.result = {
          status: 'NO_SIGNATURE',
          title: '未找到 ProCam 签名',
          detail: '该图片的 SHA-256 与本地 ProCam 记录不匹配；可能不是由本机 ProCam 拍摄，或已被重新压缩。',
          checkedAt: Date.now(),
          expectedHash: '',
          actualHash: hash,
          shortCode: '',
          signatureType: 'NONE'
        };
        promptAction.showToast({ message: '未找到匹配的签名记录' });
      }
    } catch (e) {
      hilog.info(0x0001, 'ProCamVerify', 'picker closed: %{public}s', JSON.stringify(e));
    } finally {
      this.importing = false;
    }
  }

  @Builder
  metaRow(label: string, value: string, mono: boolean = false) {
    Row({ space: 10 }) {
      Text(label).fontSize(11.5).fontColor($r('app.color.text_tertiary')).width(78)
      Text(value)
        .fontSize(11.5)
        .fontColor($r('app.color.text_primary'))
        .fontFamily(mono ? 'monospace' : 'HarmonyOS Sans')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .maxLines(2)
    }
    .width('100%')
    .constraintSize({ minHeight: 28 })
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '防伪验真',
        subtitle: '离线校验 · 图像哈希 + HUKS 签名',
        rightLabel: '相册',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => this.getUIContext().getRouter().pushUrl({ url: 'pages/GalleryPage' })
      })

      Scroll() {
        Column({ space: 14 }) {
          Row({ space: 12 }) {
            Stack() {
              Image(this.result != null && this.result!.status === 'VALID' ? $r('app.media.ic_verify') : this.result != null && this.result!.status === 'NO_SIGNATURE' ? $r('app.media.ic_info') : $r('app.media.ic_warning'))
                .width(26)
                .height(26)
                .fillColor(this.resultColor())
            }
            .width(54)
            .height(54)
            .borderRadius(16)
            .backgroundColor($r('app.color.fill_subtle'))

            Column({ space: 4 }) {
              Text(this.busy ? '正在校验…' : this.result != null ? this.result!.title : '选择一张水印照片')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.resultColor())
              Text(this.result != null ? this.result!.detail : 'ProCam 会重新计算图像 SHA-256，并用本机公钥验证签名。')
                .fontSize(11)
                .lineHeight(17)
                .fontColor($r('app.color.text_secondary'))
                .maxLines(4)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor($r('app.color.bg_card'))
          .border({ width: 0.5, color: $r('app.color.border_subtle') })

          if (this.selected != null) {
            Row({ space: 12 }) {
              Image(fileUri.getUriFromPath(this.selected!.filePath))
                .width(86)
                .height(108)
                .objectFit(ImageFit.Cover)
                .borderRadius(10)
              Column({ space: 4 }) {
                Text(this.selected!.projectName)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                Text(this.selected!.partName)
                  .fontSize(10.5)
                  .fontColor($r('app.color.text_secondary'))
                Text(Formatters.dateTime(this.selected!.createdAt))
                  .fontSize(10)
                  .fontColor($r('app.color.text_tertiary'))
                  .fontFamily('monospace')
                Text(this.selected!.tamperProof != null ? `HUKS #${this.selected!.tamperProof!.shortCode}` : '未签名')
                  .fontSize(10)
                  .fontColor(this.selected!.tamperProof != null ? $r('app.color.signal_green') : $r('app.color.text_tertiary'))
                  .fontFamily('monospace')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              if (this.selected!.tamperProof != null) {
                QRCode(WatermarkService.qrPayload(this.selected!.tamperProof!))
                  .width(64)
                  .height(64)
                  .color('#111111')
                  .backgroundColor('#FAFAFA')
              }
            }
            .width('100%')
            .padding(12)
            .borderRadius(14)
            .backgroundColor($r('app.color.bg_card'))
          }

          if (this.result != null) {
            Column({ space: 5 }) {
              this.metaRow('校验状态', this.result!.status === 'VALID' ? '原图未修改' : this.result!.status === 'TAMPERED' ? '检测到篡改' : this.result!.status === 'FILE_MISSING' ? '原图文件缺失' : this.result!.status === 'SIGNATURE_INVALID' ? '签名无效' : '无签名')
              this.metaRow('签名类型', WatermarkService.signatureLabel(this.result!.signatureType), true)
              if (this.result!.shortCode.length > 0) this.metaRow('短校验码', this.result!.shortCode, true)
              if (this.result!.expectedHash.length > 0) this.metaRow('拍摄哈希', `${this.result!.expectedHash.substring(0, 24)}…`, true)
              if (this.result!.actualHash.length > 0) this.metaRow('当前哈希', `${this.result!.actualHash.substring(0, 24)}…`, true)
              this.metaRow('校验时间', Formatters.dateTime(this.result!.checkedAt))
            }
            .width('100%')
            .padding(14)
            .borderRadius(14)
            .backgroundColor($r('app.color.bg_card'))
          }

          Row({ space: 8 }) {
            Button('校验原图')
              .layoutWeight(1)
              .height(42)
              .fontSize(12.5)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.accent_amber_ink'))
              .backgroundColor($r('app.color.accent_amber_bright'))
              .borderRadius(10)
              .enabled(!this.busy && this.selected != null)
              .onClick(() => { this.runVerify().catch(() => {}); })
            Button('模拟裁剪篡改')
              .layoutWeight(1)
              .height(42)
              .fontSize(12.5)
              .fontColor($r('app.color.text_primary'))
              .backgroundColor($r('app.color.fill_subtle'))
              .borderRadius(10)
              .enabled(this.selected != null && this.selected!.tamperProof != null)
              .onClick(() => { this.makeTampered(this.selected!).catch(() => {}); })
          }
          .width('100%')

          Button(this.importing ? '正在打开系统相册…' : '从系统相册导入校验')
            .width('100%')
            .height(42)
            .fontSize(12.5)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(10)
            .enabled(!this.importing)
            .onClick(() => { this.importPhoto().catch(() => {}); })

          Text('防伪校验在端侧完成，照片不会上传。裁剪、重新压缩或修改时间/项目字段都会导致哈希或签名失配。')
            .fontSize(10)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 4, right: 4 })

          if (this.store.photos.filter((p: PhotoRecord) => p.tamperProof != null).length > 0) {
            Text('最近的水印照片')
              .fontSize(12.5)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .padding({ left: 4, top: 4 })
            List({ space: 8 }) {
              ForEach(this.store.photos.filter((p: PhotoRecord) => p.tamperProof != null), (photo: PhotoRecord) => {
                ListItem() {
                  Row({ space: 10 }) {
                    Image(fileUri.getUriFromPath(photo.filePath))
                      .width(42)
                      .height(52)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(6)
                    Column({ space: 2 }) {
                      Text(photo.projectName).fontSize(12.5).fontColor($r('app.color.text_primary'))
                      Text(photo.tamperProof != null ? `HUKS #${photo.tamperProof!.shortCode}` : '')
                        .fontSize(9.5)
                        .fontColor($r('app.color.text_tertiary'))
                        .fontFamily('monospace')
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)
                    if (this.selected != null && this.selected!.id === photo.id) {
                      Text('已选').fontSize(10).fontColor($r('app.color.accent_amber'))
                    }
                  }
                  .width('100%')
                  .padding(8)
                  .borderRadius(10)
                  .backgroundColor($r('app.color.bg_card'))
                  .onClick(() => { this.selectPhoto(photo).catch(() => {}); })
                }
              }, (photo: PhotoRecord) => photo.id)
            }
            .height(68)
            .listDirection(Axis.Horizontal)
            .scrollBar(BarState.Off)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
        .padding({ left: 16, right: 16, top: 4, bottom: 30 })
      }
      .align(Alignment.Top)
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_primary'))
  }
}
