import { promptAction } from '@kit.ArkUI';
import { Formatters } from '../common/Formatters';
import { PhotoRecord, ProjectRecord } from '../common/Types';
import { HdsRow, NavHeaderBar } from '../components/Hds';
import { AppStore } from '../services/AppStore';
import { ThemeManager } from '../services/ThemeManager';

@Entry
@ComponentV2
struct ProjectsPage {
  @Local store: AppStore = AppStore.getInstance();

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private countOf(project: ProjectRecord): number {
    let n = 0;
    for (let i = 0; i < this.store.photos.length; i++) {
      if (this.store.photos[i].projectId === project.id) n++;
    }
    return n;
  }

  private openEdit(id: string): void {
    this.getUIContext().getRouter().pushUrl({ url: 'pages/ProjectEditPage', params: { projectId: id } });
  }

  private confirmDelete(project: ProjectRecord): void {
    promptAction.showDialog({
      title: '删除项目',
      message: `删除「${project.name}」？已拍摄成片不会被删除，但会失去项目归档信息。`,
      buttons: [
        { text: '取消', color: '#71717A' },
        { text: '删除', color: '#FF3B30' }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.store.deleteProject(project.id).then(() => {
          promptAction.showToast({ message: '项目已删除' });
        });
      }
    }).catch(() => {});
  }

  @Builder
  projectCard(project: ProjectRecord) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Stack() {
          Image($r('app.media.ic_project'))
            .width(18)
            .height(18)
            .fillColor(this.store.settings.currentProjectId === project.id ? '#FFD60A' : $r('app.color.text_secondary'))
        }
        .width(36)
        .height(36)
        .borderRadius(10)
        .backgroundColor($r('app.color.fill_subtle'))

        Column({ space: 2 }) {
          Row({ space: 6 }) {
            Text(project.name)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            if (this.store.settings.currentProjectId === project.id) {
              Text('当前')
                .fontSize(8)
                .fontWeight(FontWeight.Bold)
                .fontColor('#111111')
                .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                .borderRadius(3)
                .backgroundColor('#FFD60A')
            }
          }
          Text(project.partName)
            .fontSize(10.5)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(1)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Text(`${this.countOf(project)} 张`)
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
          .fontFamily('monospace')
      }
      .width('100%')

      Text(project.address)
        .fontSize(10.5)
        .fontColor($r('app.color.text_tertiary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Row({ space: 6 }) {
        Text(`${Math.abs(project.latitude).toFixed(4)}°${project.latitude >= 0 ? 'N' : 'S'} ${Math.abs(project.longitude).toFixed(4)}°${project.longitude >= 0 ? 'E' : 'W'}`)
          .fontSize(9.5)
          .fontColor($r('app.color.text_tertiary'))
          .fontFamily('monospace')
        Blank()
        if (this.store.settings.currentProjectId !== project.id) {
          Text('设为当前')
            .fontSize(10.5)
            .fontColor($r('app.color.accent_amber'))
            .padding({ left: 4, right: 4 })
            .onClick(() => {
              this.store.updateSettings({ currentProjectId: project.id }).then(() => {
                promptAction.showToast({ message: `已切换至 ${project.name}` });
              });
            })
        }
        Text('编辑')
          .fontSize(10.5)
          .fontColor($r('app.color.text_secondary'))
          .padding({ left: 4, right: 4 })
          .onClick(() => this.openEdit(project.id))
        Text('删除')
          .fontSize(10.5)
          .fontColor($r('app.color.danger'))
          .padding({ left: 4, right: 4 })
          .onClick(() => this.confirmDelete(project))
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(14)
    .backgroundColor($r('app.color.bg_card'))
    .border({
      width: this.store.settings.currentProjectId === project.id ? 1.2 : 0.5,
      color: this.store.settings.currentProjectId === project.id ? $r('app.color.accent_amber_bright') : $r('app.color.border_subtle')
    })
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '水印项目',
        subtitle: `${this.store.projects.length} 个项目 · 按项目归档成片`,
        rightLabel: '新建',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => this.openEdit('')
      })

      Scroll() {
        Column({ space: 10 }) {
          if (this.store.projects.length === 0) {
            Column({ space: 10 }) {
              Text('还没有工程水印项目').fontSize(14).fontColor($r('app.color.text_secondary'))
              Button('新建项目')
                .height(40)
                .fontSize(13)
                .fontColor($r('app.color.accent_amber_ink'))
                .backgroundColor($r('app.color.accent_amber_bright'))
                .borderRadius(10)
                .onClick(() => this.openEdit(''))
            }
            .width('100%')
            .padding({ top: 60 })
          } else {
            ForEach(this.store.projects, (project: ProjectRecord) => {
              this.projectCard(project)
            }, (project: ProjectRecord) => project.id)

            Text('项目名称、部位与地址会写入工程水印，并参与 HUKS 签名元数据。修改项目字段不会影响已拍摄照片的校验。')
              .fontSize(10)
              .lineHeight(15)
              .fontColor($r('app.color.text_tertiary'))
              .padding({ top: 6, left: 2, right: 2 })
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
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
