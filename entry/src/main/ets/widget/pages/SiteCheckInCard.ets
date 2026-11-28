const siteCheckInStorage = new LocalStorage();

@Entry(siteCheckInStorage)
@Component
struct SiteCheckInCard {
  @LocalStorageProp('projectName') projectName: string = '锦江三期B2';
  @LocalStorageProp('todayCount') todayCount: number = 0;
  @LocalStorageProp('shortCode') shortCode: string = 'PC-——-——';
  @LocalStorageProp('signed') signed: boolean = false;
  @LocalStorageProp('updatedText') updatedText: string = '尚未拍摄';

  build() {
    Column({ space: 9 }) {
      Row() {
        Text(this.projectName)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FAFAFA')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Blank()
        Text('今日 ')
          .fontSize(11)
          .fontColor('#8CFFFFFF')
        Text(`${this.todayCount}`)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFD60A')
        Text(' 张')
          .fontSize(11)
          .fontColor('#8CFFFFFF')
      }
      .width('100%')

      Row({ space: 6 }) {
        Row()
          .width(6)
          .height(6)
          .borderRadius(3)
          .backgroundColor(this.signed ? '#30D158' : '#8CFFFFFF')
        Text(`${this.updatedText} · ${this.shortCode}`)
          .fontSize(10.5)
          .fontColor('#9EFFFFFF')
          .fontFamily('monospace')
          .maxLines(1)
      }
      .width('100%')

      Row({ space: 8 }) {
        Button('打卡')
          .layoutWeight(1)
          .height(32)
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#111111')
          .backgroundColor('#FFD60A')
          .borderRadius(999)
          .onClick(() => {
            postCardAction(this, {
              action: 'router',
              abilityName: 'EntryAbility',
              params: { menuCode: 'watermark' }
            });
          })
        Button('验真')
          .layoutWeight(1)
          .height(32)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FAFAFA')
          .backgroundColor('#1AFFFFFF')
          .borderRadius(999)
          .onClick(() => {
            postCardAction(this, {
              action: 'router',
              abilityName: 'EntryAbility',
              params: { menuCode: 'verify' }
            });
          })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding(15)
    .backgroundColor('#141416')
    .borderRadius(20)
  }
}
