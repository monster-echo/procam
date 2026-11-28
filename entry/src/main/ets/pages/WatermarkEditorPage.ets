import { promptAction } from '@kit.ArkUI';
import { Formatters } from '../common/Formatters';
import { LocationSnapshot, ProjectRecord, WatermarkPosition, WatermarkTemplate } from '../common/Types';
import { NavHeaderBar, SectionLabel, ToggleRow } from '../components/Hds';
import { WatermarkOverlay } from '../components/WatermarkOverlay';
import { AppStore } from '../services/AppStore';
import { LocationService } from '../services/LocationService';
import { ThemeManager } from '../services/ThemeManager';

@Entry
@ComponentV2
struct WatermarkEditorPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local template: WatermarkTemplate = AppStore.emptyTemplate();
  @Local project: ProjectRecord = {
    id: '', name: '', partName: '', address: '', latitude: 30.5731, longitude: 104.0612,
    note: '', photographer: '王工', weather: '多云 18℃', altitude: 498, active: true, createdAt: 0
  };
  @Local location: LocationSnapshot = LocationService.fallback(null);
  @Local now: number = Date.now();
  @Local shortCode: string = 'PC-8F3A-91C2';

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    this.template = this.copyTemplate(this.store.currentTemplate());
    this.project = this.copyProject(this.store.currentProject());
    this.location = LocationService.fallback(this.project);
    if (this.store.photos.length > 0 && this.store.photos[0].tamperProof != null) {
      this.shortCode = this.store.photos[0].tamperProof!.shortCode;
    }
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private copyTemplate(t: WatermarkTemplate): WatermarkTemplate {
    return {
      id: t.id, name: t.name, style: t.style, position: t.position, opacity: t.opacity,
      showWeather: t.showWeather, showAltitude: t.showAltitude, showPhotographer: t.showPhotographer,
      showNote: t.showNote, enableTamperProof: t.enableTamperProof, isProOnly: t.isProOnly
    };
  }

  private copyProject(p: ProjectRecord): ProjectRecord {
    return {
      id: p.id, name: p.name, partName: p.partName, address: p.address, latitude: p.latitude,
      longitude: p.longitude, note: p.note, photographer: p.photographer, weather: p.weather,
      altitude: p.altitude, active: p.active, createdAt: p.createdAt
    };
  }

  private applyTemplate(patch: (t: WatermarkTemplate) => void): void {
    const next = this.copyTemplate(this.template);
    patch(next);
    this.template = next;
  }

  private applyProject(patch: (p: ProjectRecord) => void): void {
    const next = this.copyProject(this.project);
    patch(next);
    this.project = next;
  }

  private positionLabel(pos: WatermarkPosition): string {
    if (pos === 'TOP_LEFT') return '左上';
    if (pos === 'TOP_RIGHT') return '右上';
    if (pos === 'BOTTOM_RIGHT') return '右下';
    return '左下';
  }

  private async save(): Promise<void> {
    if (this.project.name.trim().length === 0) {
      promptAction.showToast({ message: '项目名称不能为空' });
      return;
    }
    await this.store.updateTemplate(this.template);
    const existing = this.store.projectById(this.project.id);
    if (existing != null) {
      const next = this.copyProject(this.project);
      await this.store.updateProject(next);
    }
    await this.store.updateSettings({
      watermarkTemplateId: this.template.id,
      currentProjectId: this.project.id
    });
    promptAction.showToast({ message: '水印模板已保存' });
    this.getUIContext().getRouter().back();
  }

  @Builder
  field(label: string, value: string, onChange: (v: string) => void, placeholder: string) {
    Column({ space: 4 }) {
      Text(label).fontSize(10.5).fontColor($r('app.color.text_tertiary')).width('100%')
      TextInput({ text: value, placeholder: placeholder })
        .height(40)
        .fontSize(13.5)
        .fontColor($r('app.color.text_primary'))
        .placeholderColor($r('app.color.text_tertiary'))
        .backgroundColor($r('app.color.bg_card'))
        .borderRadius(9)
        .onChange((v: string) => onChange(v))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '水印编辑',
        subtitle: '实时预览 · 字段、位置与防伪签名',
        rightLabel: '保存',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => { this.save().catch(() => {}); }
      })

      Scroll() {
        Column({ space: 12 }) {
          Stack({ alignContent: Alignment.BottomStart }) {
            Image($rawfile('demo/scene_gallery.jpg'))
              .width('100%')
              .height(190)
              .objectFit(ImageFit.Cover)
            WatermarkOverlay({
              template: this.template,
              project: this.project,
              timeText: Formatters.dateTime(this.now),
              coordinateText: LocationService.coordinateText(this.location),
              address: this.location.address,
              shortCode: this.shortCode,
              signed: this.template.enableTamperProof,
              visible: true,
              qrPayload: `procam://verify?code=${this.shortCode}`,
              compact: false
            })
          }
          .width('100%')
          .height(190)
          .borderRadius(14)
          .clip(true)
          .border({ width: 0.5, color: $r('app.color.border_subtle') })

          SectionLabel({ text: '模板风格' })
          Scroll() {
            Row({ space: 6 }) {
              ForEach(this.store.templates, (t: WatermarkTemplate) => {
                Text(t.name)
                  .fontSize(11)
                  .fontWeight(this.template.id === t.id ? FontWeight.Medium : FontWeight.Normal)
                  .fontColor(this.template.id === t.id ? $r('app.color.accent_amber_ink') : $r('app.color.text_secondary'))
                  .height(30)
                  .padding({ left: 11, right: 11 })
                  .borderRadius(15)
                  .backgroundColor(this.template.id === t.id ? $r('app.color.accent_amber_bright') : $r('app.color.fill_subtle'))
                  .onClick(() => {
                    this.template = this.copyTemplate(t);
                  })
              }, (t: WatermarkTemplate) => t.id)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .width('100%')
          .padding({ left: 16, right: 16 })
          .scrollBar(BarState.Off)

          SectionLabel({ text: '水印位置' })
          Row({ space: 8 }) {
            ForEach(['TOP_LEFT', 'TOP_RIGHT', 'BOTTOM_LEFT', 'BOTTOM_RIGHT'], (pos: string) => {
              Text(this.positionLabel(pos as WatermarkPosition))
                .fontSize(12)
                .fontColor(this.template.position === pos ? $r('app.color.accent_amber_ink') : $r('app.color.text_secondary'))
                .textAlign(TextAlign.Center)
                .layoutWeight(1)
                .height(34)
                .borderRadius(10)
                .backgroundColor(this.template.position === pos ? $r('app.color.accent_amber_bright') : $r('app.color.fill_subtle'))
                .onClick(() => {
                  this.applyTemplate((t: WatermarkTemplate) => { t.position = pos as WatermarkPosition; });
                })
            }, (pos: string) => pos)
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          Row({ space: 10 }) {
            Text('不透明度')
              .fontSize(11)
              .fontColor($r('app.color.text_tertiary'))
              .width(58)
            Slider({ value: this.template.opacity * 100, min: 40, max: 100, step: 1 })
              .layoutWeight(1)
              .selectedColor($r('app.color.accent_amber_bright'))
              .trackColor($r('app.color.fill_subtle'))
              .onChange((v: number) => {
                this.applyTemplate((t: WatermarkTemplate) => { t.opacity = v / 100; });
              })
            Text(`${Math.round(this.template.opacity * 100)}%`)
              .fontSize(10.5)
              .fontColor($r('app.color.text_secondary'))
              .width(34)
              .textAlign(TextAlign.End)
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          Column() {
            ToggleRow({
              title: '显示天气与海拔', checked: this.template.showWeather,
              onChange: (v: boolean) => {
                this.applyTemplate((t: WatermarkTemplate) => { t.showWeather = v; t.showAltitude = v; });
              }
            })
            ToggleRow({
              title: '显示拍摄人', checked: this.template.showPhotographer,
              onChange: (v: boolean) => {
                this.applyTemplate((t: WatermarkTemplate) => { t.showPhotographer = v; });
              }
            })
            ToggleRow({
              title: '显示备注', checked: this.template.showNote,
              onChange: (v: boolean) => {
                this.applyTemplate((t: WatermarkTemplate) => { t.showNote = v; });
              }
            })
            ToggleRow({
              title: 'HUKS 硬件防伪签名', checked: this.template.enableTamperProof, showDivider: false,
              onChange: (v: boolean) => {
                this.applyTemplate((t: WatermarkTemplate) => { t.enableTamperProof = v; });
              }
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          SectionLabel({ text: '项目字段' })
          Column({ space: 10 }) {
            this.field('项目名称', this.project.name, (v: string) => {
              this.applyProject((p: ProjectRecord) => { p.name = v; });
            }, '锦江三期B2')
            this.field('施工部位', this.project.partName, (v: string) => {
              this.applyProject((p: ProjectRecord) => { p.partName = v; });
            }, '主体结构 · 12F 梁板')
            this.field('地址', this.project.address, (v: string) => {
              this.applyProject((p: ProjectRecord) => { p.address = v; });
            }, '成都市锦江区三圣乡')
            Row({ space: 10 }) {
              Column() {
                this.field('拍摄人', this.project.photographer, (v: string) => {
                  this.applyProject((p: ProjectRecord) => { p.photographer = v; });
                }, '王工')
              }
              .layoutWeight(1)
              Column() {
                this.field('天气', this.project.weather, (v: string) => {
                  this.applyProject((p: ProjectRecord) => { p.weather = v; });
                }, '多云 18℃')
              }
              .layoutWeight(1)
            }
            .width('100%')
            this.field('备注', this.project.note, (v: string) => {
              this.applyProject((p: ProjectRecord) => { p.note = v; });
            }, '今日检查 12F 梁板钢筋绑扎')
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          Text('水印与字段在拍摄时合成；已拍摄照片的校验以拍摄当时的元数据为准。')
            .fontSize(10)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 18, right: 18, bottom: 28 })
        }
        .width('100%')
        .constraintSize({ maxWidth: 680 })
        .padding({ top: 4 })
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
