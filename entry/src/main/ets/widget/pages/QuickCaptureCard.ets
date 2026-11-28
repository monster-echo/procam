const quickCaptureStorage = new LocalStorage();

@Entry(quickCaptureStorage)
@Component
struct QuickCaptureCard {
  build() {
    Column({ space: 10 }) {
      Row() {
        Text('ProCam')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FAFAFA')
        Blank()
        Row()
          .width(6)
          .height(6)
          .borderRadius(3)
          .backgroundColor('#FFD60A')
      }
      .width('100%')

      Column({ space: 8 }) {
        Row({ space: 8 }) {
          this.actionTile('构图', $r('app.media.ic_grid'), 'grid')
          this.actionTile('水印', $r('app.media.ic_watermark'), 'watermark')
        }
        .layoutWeight(1)
        Row({ space: 8 }) {
          this.actionTile('色卡', $r('app.media.ic_color'), 'color')
          this.actionTile('监看', $r('app.media.ic_monitor'), 'monitor')
        }
        .layoutWeight(1)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding(14)
    .backgroundColor('#141416')
    .borderRadius(20)
  }

  @Builder
  actionTile(label: string, icon: Resource, menu: string) {
    Column({ space: 4 }) {
      Image(icon)
        .width(20)
        .height(20)
        .fillColor('#FAFAFA')
      Text(label)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FAFAFA')
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#14FFFFFF')
    .borderRadius(12)
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: { menuCode: menu }
      });
    })
  }
}
