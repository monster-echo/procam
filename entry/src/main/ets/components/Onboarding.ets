@ComponentV2
export struct Onboarding {
  @Param onFinish: () => void = () => {};
  @Local step: number = 0;

  private titles(): string[] {
    return ['拍前就拍对', '直出就是风格', '每张照片都能证明'];
  }

  private details(): string[] {
    return [
      '端侧 AI 实时识别人物与主体，用几何箭头和轻振动告诉你「往左半步、放低机位」，对齐黄金点位后自动变绿。',
      'XMAGE 自然、胶片、电影、黑白与 40 款风格色卡实时预览，强度可调，成片与预览保持一致。',
      '工程水印自动写入时间、定位、项目与部位；HUKS 硬件签名生成不可伪造的校验码，任何人可离线验真。'
    ];
  }

  private icons(): Resource[] {
    return [$r('app.media.ic_focus'), $r('app.media.ic_color'), $r('app.media.ic_watermark')];
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#F20A0A0A')
        .backdropBlur(16)

      Column() {
        Row() {
          Text('ProCam')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FAFAFA')
          Blank()
          Text('跳过')
            .fontSize(13)
            .fontColor('rgba(255,255,255,0.58)')
            .onClick(() => this.onFinish())
        }
        .width('100%')
        .padding({ left: 22, right: 22, top: 10 })

        Blank()

        Column({ space: 18 }) {
          Stack() {
            Image(this.icons()[this.step])
              .width(38)
              .height(38)
              .fillColor('#111111')
          }
          .width(86)
          .height(86)
          .borderRadius(26)
          .backgroundColor('#FFD60A')
          .shadow({ radius: 24, color: 'rgba(255,214,10,0.32)' })

          Text(this.titles()[this.step])
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FAFAFA')

          Text(this.details()[this.step])
            .fontSize(13.5)
            .lineHeight(22)
            .fontColor('rgba(255,255,255,0.66)')
            .textAlign(TextAlign.Center)
            .constraintSize({ maxWidth: 320 })
        }
        .width('100%')
        .padding({ left: 32, right: 32 })

        Blank()

        Row({ space: 6 }) {
          ForEach([0, 1, 2], (i: number) => {
            Row()
              .width(i === this.step ? 18 : 5)
              .height(5)
              .borderRadius(3)
              .backgroundColor(i === this.step ? '#FFD60A' : 'rgba(255,255,255,0.24)')
              .animation({ duration: 220, curve: Curve.EaseOut })
          })
        }
        .height(16)

        Button(this.step === 2 ? '开始拍摄' : '下一步')
          .width('90%')
          .height(50)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#111111')
          .backgroundColor('#FFD60A')
          .borderRadius(14)
          .margin({ top: 18, bottom: 28 })
          .onClick(() => {
            if (this.step < 2) {
              this.step += 1;
            } else {
              this.onFinish();
            }
          })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}
