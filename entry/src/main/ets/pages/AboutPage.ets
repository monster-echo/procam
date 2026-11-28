import { AppConstants } from '../common/Constants';
import { NavHeaderBar, SectionLabel } from '../components/Hds';
import { ThemeManager } from '../services/ThemeManager';

@Entry
@ComponentV2
struct AboutPage {
  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  @Builder
  capability(icon: Resource, title: string, desc: string) {
    Row({ space: 12 }) {
      Stack() {
        Image(icon).width(20).height(20).fillColor($r('app.color.accent_amber'))
      }
      .width(40)
      .height(40)
      .borderRadius(11)
      .backgroundColor($r('app.color.accent_amber_tint'))
      Column({ space: 2 }) {
        Text(title).fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary'))
        Text(desc).fontSize(10.5).lineHeight(16).fontColor($r('app.color.text_secondary'))
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .borderRadius(12)
    .backgroundColor($r('app.color.bg_card'))
  }

  @Builder
  linkRow(title: string, onTap: () => void) {
    Row() {
      Text(title).fontSize(14).fontColor($r('app.color.text_primary'))
      Blank()
      Image($r('app.media.ic_chevron_right')).width(16).height(16).fillColor($r('app.color.text_tertiary'))
    }
    .width('100%')
    .constraintSize({ minHeight: 48 })
    .padding({ left: 14, right: 14 })
    .backgroundColor($r('app.color.bg_card'))
    .onClick(() => onTap())
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '关于 ProCam',
        subtitle: `版本 ${AppConstants.VERSION_NAME} (${AppConstants.VERSION_CODE})`,
        onBack: () => this.getUIContext().getRouter().back()
      })

      Scroll() {
        Column({ space: 12 }) {
          Column({ space: 8 }) {
            Image($r('app.media.layered_image'))
              .width(74)
              .height(74)
              .borderRadius(18)
            Text('ProCam 构图大师')
              .fontSize(21)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('会教你拍、帮你拍、替你证明的鸿蒙原生相机')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
            Text('AI 构图引导 · XMAGE 色卡 · 分布式监看 · 工程防伪水印')
              .fontSize(10.5)
              .fontColor($r('app.color.text_tertiary'))
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .padding({ top: 18, bottom: 8 })

          SectionLabel({ text: '核心能力' })
          Column({ space: 8 }) {
            this.capability($r('app.media.ic_focus'), '端侧 AI 构图', '骨骼点与主体识别在 NPU 本地运行，给出方向箭头、文字与轻振动提示')
            this.capability($r('app.media.ic_color'), 'XMAGE / 胶片色卡', '40 款实时颜色矩阵，强度可调，直出与预览一致')
            this.capability($r('app.media.ic_watermark'), '工程防伪水印', '时间、定位、项目、部位与 HUKS 签名，离线可校验')
            this.capability($r('app.media.ic_monitor'), '多设备协同', '同账号平板 / 手表监看与遥控快门，点对点低延迟')
          }
          .width('100%')

          SectionLabel({ text: '隐私承诺' })
          Column({ space: 8 }) {
            Text('ProCam 不采集人脸特征、不上传照片、不内置广告或第三方统计 SDK。构图分析、超分与签名全部在设备端完成。')
              .fontSize(12)
              .lineHeight(19)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .padding(14)
              .borderRadius(12)
              .backgroundColor($r('app.color.bg_card'))
          }
          .width('100%')

          SectionLabel({ text: '法律与反馈' })
          Column() {
            this.linkRow('用户协议', () => this.getUIContext().getRouter().pushUrl({ url: 'pages/LegalDocPage', params: { docType: 'terms' } }))
            Row().width('100%').height(0.5).backgroundColor($r('app.color.divider')).margin({ left: 14 })
            this.linkRow('隐私政策', () => this.getUIContext().getRouter().pushUrl({ url: 'pages/LegalDocPage', params: { docType: 'privacy' } }))
            Row().width('100%').height(0.5).backgroundColor($r('app.color.divider')).margin({ left: 14 })
            this.linkRow('个人信息收集清单', () => this.getUIContext().getRouter().pushUrl({ url: 'pages/LegalDocPage', params: { docType: 'collection' } }))
            Row().width('100%').height(0.5).backgroundColor($r('app.color.divider')).margin({ left: 14 })
            this.linkRow('第三方信息共享清单', () => this.getUIContext().getRouter().pushUrl({ url: 'pages/LegalDocPage', params: { docType: 'thirdparty' } }))
          }
          .width('100%')
          .borderRadius(14)
          .clip(true)

          Text('ProCam 是独立第三方应用，与华为技术有限公司无隶属关系。XMAGE、HarmonyOS、HUKS 等名称归其权利人所有。')
            .fontSize(9.5)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .textAlign(TextAlign.Center)
            .padding({ top: 4, left: 10, right: 10 })

          Text('联系邮箱 hello@zhongbei.tech · 意见反馈可在设置中提交')
            .fontSize(9.5)
            .fontColor($r('app.color.text_tertiary'))
            .textAlign(TextAlign.Center)
            .padding({ top: 2 })

          Text(`${AppConstants.ICP}`)
            .fontSize(9.5)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ top: 4, bottom: 30 })
        }
        .width('100%')
        .constraintSize({ maxWidth: 680 })
        .padding({ left: 16, right: 16 })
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
