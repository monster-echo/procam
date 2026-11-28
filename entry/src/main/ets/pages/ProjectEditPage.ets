import { promptAction } from '@kit.ArkUI';
import { ProjectRecord } from '../common/Types';
import { NavHeaderBar } from '../components/Hds';
import { AppStore } from '../services/AppStore';
import { ThemeManager } from '../services/ThemeManager';

interface ProjectEditParams {
  projectId: string;
}

@Entry
@ComponentV2
struct ProjectEditPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local name: string = '';
  @Local partName: string = '';
  @Local address: string = '';
  @Local latitude: string = '30.5731';
  @Local longitude: string = '104.0612';
  @Local photographer: string = '王工';
  @Local weather: string = '多云 18℃';
  @Local altitude: string = '498';
  @Local note: string = '';
  @Local editingId: string = '';

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    const params = this.getUIContext().getRouter().getParams() as ProjectEditParams;
    if (params != null && params.projectId != null && params.projectId.length > 0) {
      const project = this.store.projectById(params.projectId);
      if (project != null) this.fill(project);
    } else {
      this.name = '新工程';
      this.partName = '现场记录';
      this.address = '成都市 · 手动地址';
    }
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private fill(p: ProjectRecord): void {
    this.editingId = p.id;
    this.name = p.name;
    this.partName = p.partName;
    this.address = p.address;
    this.latitude = `${p.latitude}`;
    this.longitude = `${p.longitude}`;
    this.photographer = p.photographer;
    this.weather = p.weather;
    this.altitude = `${p.altitude}`;
    this.note = p.note;
  }

  private async save(): Promise<void> {
    if (this.name.trim().length === 0) {
      promptAction.showToast({ message: '请填写项目名称' });
      return;
    }
    const lat = Number.parseFloat(this.latitude);
    const lng = Number.parseFloat(this.longitude);
    const alt = Number.parseFloat(this.altitude);
    if (this.editingId.length === 0) {
      await this.store.createProject(this.name, this.partName, this.address,
        Number.isNaN(lat) ? 30.5731 : lat, Number.isNaN(lng) ? 104.0612 : lng);
      const created = this.store.currentProject();
      created.photographer = this.photographer;
      created.weather = this.weather;
      created.altitude = Number.isNaN(alt) ? 498 : alt;
      created.note = this.note;
      await this.store.updateProject(created);
    } else {
      const existing = this.store.projectById(this.editingId);
      if (existing != null) {
        existing.name = this.name.trim();
        existing.partName = this.partName.trim();
        existing.address = this.address.trim();
        existing.latitude = Number.isNaN(lat) ? existing.latitude : lat;
        existing.longitude = Number.isNaN(lng) ? existing.longitude : lng;
        existing.photographer = this.photographer;
        existing.weather = this.weather;
        existing.altitude = Number.isNaN(alt) ? existing.altitude : alt;
        existing.note = this.note;
        await this.store.updateProject(existing);
        await this.store.updateSettings({ currentProjectId: existing.id });
      }
    }
    promptAction.showToast({ message: '项目已保存' });
    this.getUIContext().getRouter().back();
  }

  @Builder
  field(label: string, value: string, placeholder: string, onChange: (v: string) => void, keyboard: InputType = InputType.Normal) {
    Column({ space: 5 }) {
      Text(label)
        .fontSize(11)
        .fontColor($r('app.color.text_tertiary'))
        .width('100%')
      TextInput({ text: value, placeholder: placeholder })
        .height(42)
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
        .placeholderColor($r('app.color.text_tertiary'))
        .backgroundColor($r('app.color.bg_card'))
        .borderRadius(10)
        .type(keyboard)
        .onChange((v: string) => onChange(v))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      NavHeaderBar({
        title: this.editingId.length === 0 ? '新建项目' : '编辑项目',
        subtitle: '项目字段会写入水印与签名元数据',
        rightLabel: '保存',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => { this.save().catch(() => {}); }
      })

      Scroll() {
        Column({ space: 12 }) {
          this.field('项目名称', this.name, '如：锦江三期B2', (v: string) => { this.name = v; })
          this.field('施工部位', this.partName, '如：主体结构 · 12F 梁板', (v: string) => { this.partName = v; })
          this.field('地址', this.address, '如：成都市锦江区三圣乡', (v: string) => { this.address = v; })

          Row({ space: 10 }) {
            Column() {
              this.field('纬度', this.latitude, '30.5731', (v: string) => { this.latitude = v; }, InputType.Number)
            }
            .layoutWeight(1)
            Column() {
              this.field('经度', this.longitude, '104.0612', (v: string) => { this.longitude = v; }, InputType.Number)
            }
            .layoutWeight(1)
          }
          .width('100%')

          Row({ space: 10 }) {
            Column() {
              this.field('拍摄人', this.photographer, '王工', (v: string) => { this.photographer = v; })
            }
            .layoutWeight(1)
            Column() {
              this.field('天气', this.weather, '多云 18℃', (v: string) => { this.weather = v; })
            }
            .layoutWeight(1)
          }
          .width('100%')

          Row({ space: 10 }) {
            Column() {
              this.field('海拔 (m)', this.altitude, '498', (v: string) => { this.altitude = v; }, InputType.Number)
            }
            .layoutWeight(1)
            Column()
              .layoutWeight(1)
          }
          .width('100%')

          Column({ space: 5 }) {
            Text('备注')
              .fontSize(11)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
            TextArea({ text: this.note, placeholder: '如：今日检查 12F 梁板钢筋绑扎与保护层厚度' })
              .height(100)
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .placeholderColor($r('app.color.text_tertiary'))
              .backgroundColor($r('app.color.bg_card'))
              .borderRadius(10)
              .padding(12)
              .onChange((v: string) => { this.note = v; })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Text('经纬度可手填，也可在拍摄时授权定位自动覆盖。项目字段会参与 HUKS 签名，修改模板字段不会导致已拍照片失效。')
            .fontSize(10)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 2, right: 2, top: 4 })
        }
        .width('100%')
        .constraintSize({ maxWidth: 680 })
        .padding({ left: 16, right: 16, top: 6, bottom: 30 })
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
