@ComponentV2
export struct PrivacyDialog {
  @Param onAccept: () => void = () => {};
  @Param onDecline: () => void = () => {};
  @Param onOpenDoc: (key: string) => void = (key: string) => {};

  @Builder
  bullet(text: string) {
    Row({ space: 8 }) {
      Circle()
        .width(5)
        .height(5)
        .fill($r('app.color.accent_amber'))
        .margin({ top: 6 })
      Text(text)
        .fontSize(12.5)
        .lineHeight(19)
        .fontColor($r('app.color.text_secondary'))
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000')
        .backdropBlur(14)

      Column({ space: 16 }) {
        Row({ space: 10 }) {
          Stack() {
            Image($r('app.media.ic_watermark'))
              .width(22)
              .height(22)
              .fillColor('#111111')
          }
          .width(38)
          .height(38)
          .borderRadius(10)
          .backgroundColor($r('app.color.accent_amber_bright'))

          Column({ space: 2 }) {
            Text('欢迎使用 ProCam')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('会教你拍、帮你拍、替你证明的鸿蒙原生相机')
              .fontSize(11)
              .fontColor($r('app.color.text_secondary'))
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')

        Column({ space: 10 }) {
          Text('隐私与端侧处理说明')
            .fontSize(13.5)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))

          this.bullet('构图分析、主体分割与图像超分全部在设备端侧完成，照片不会上传到任何服务器。')
          this.bullet('相机仅在取景与拍摄时调用；位置信息仅在开启工程水印时按需读取，可随时改用手填地址。')
          this.bullet('防伪水印使用 HUKS 硬件密钥在 TEE 内签名，私钥永不出端；App 不含广告或第三方统计 SDK。')
          this.bullet('双机监看通过同账号可信设备点对点连接，不经过 ProCam 服务器。')

          Text() {
            Span('继续即表示你已阅读并同意 ')
            Span('《用户协议》')
              .fontColor($r('app.color.accent_amber'))
              .onClick(() => this.onOpenDoc('terms'))
            Span(' 与 ')
            Span('《隐私政策》')
              .fontColor($r('app.color.accent_amber'))
              .onClick(() => this.onOpenDoc('privacy'))
          }
          .fontSize(12.5)
          .lineHeight(19)
          .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .padding(14)
        .borderRadius(12)
        .backgroundColor($r('app.color.bg_elevated'))
        .alignItems(HorizontalAlign.Start)

        Row({ space: 10 }) {
          Button('不同意并退出')
            .layoutWeight(1)
            .height(44)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .backgroundColor($r('app.color.fill_subtle'))
            .borderRadius(10)
            .onClick(() => this.onDecline())
          Button('同意并继续')
            .layoutWeight(1)
            .height(44)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.accent_amber_ink'))
            .backgroundColor($r('app.color.accent_amber_bright'))
            .borderRadius(10)
            .onClick(() => this.onAccept())
        }
        .width('100%')
      }
      .width('90%')
      .constraintSize({ maxWidth: 440 })
      .padding(22)
      .borderRadius(22)
      .backgroundColor($r('app.color.bg_card'))
      .shadow({ radius: 30, color: 'rgba(0,0,0,0.35)', offsetY: 12 })
    }
    .width('100%')
    .height('100%')
  }
}
