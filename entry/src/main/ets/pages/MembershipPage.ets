import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { NavHeaderBar } from '../components/Hds';
import { AppStore } from '../services/AppStore';
import { IapPlan, IapService } from '../services/IapService';
import { ThemeManager } from '../services/ThemeManager';

@Entry
@ComponentV2
struct MembershipPage {
  @Local store: AppStore = AppStore.getInstance();
  @Local selected: number = 0;
  @Local busy: boolean = false;
  @Local status: string = '';

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private async purchase(): Promise<void> {
    if (this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.busy = true;
    const plan = IapService.PLANS[this.selected];
    const result = await IapService.purchase(ctx, plan);
    this.busy = false;
    this.status = result.message;
    if (result.success) {
      await this.store.unlockMembership(result.tier);
      promptAction.showToast({ message: result.message });
    }
  }

  private async restore(): Promise<void> {
    if (this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.busy = true;
    const result = await IapService.restore(ctx);
    this.busy = false;
    this.status = result.message;
    promptAction.showToast({ message: result.message });
  }

  @Builder
  benefit(icon: Resource, title: string, desc: string) {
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

  build() {
    Column() {
      NavHeaderBar({
        title: 'ProCam 会员',
        subtitle: '一次买断 · 华为账号多端通用',
        rightLabel: '恢复购买',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => { this.restore().catch(() => {}); }
      })

      Scroll() {
        Column({ space: 16 }) {
          Column({ space: 10 }) {
            Row({ space: 12 }) {
              Stack() {
                Image($r('app.media.ic_watermark')).width(28).height(28).fillColor('#111111')
              }
              .width(52)
              .height(52)
              .borderRadius(15)
              .backgroundColor('#FFD60A')
              Column({ space: 4 }) {
                Text(this.store.isPro() ? 'ProCam Pro 已激活' : '解锁完整的 ProCam 创作体验')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                Text(this.store.isPro() ? '感谢支持，全部专业能力已在本机可用' : '不是订阅 · 不自动续费 · 同账号多端恢复')
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
          }
          .width('100%')
          .padding(18)
          .borderRadius(18)
          .backgroundColor($r('app.color.accent_amber_tint'))
          .border({ width: 0.8, color: $r('app.color.accent_amber_bright') })

          if (!IapService.isSupported()) {
            Row({ space: 8 }) {
              Image($r('app.media.ic_info')).width(16).height(16).fillColor($r('app.color.warning'))
              Text('当前为可独立编译的开发构建，尚未接入 HMS IAP Kit。下方按钮会开启本机体验权益；正式上架前替换 IapService 即可按标价购买。')
                .fontSize(10.5)
                .lineHeight(16)
                .fontColor($r('app.color.text_secondary'))
                .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .borderRadius(10)
            .backgroundColor($r('app.color.bg_card'))
            .border({ width: 0.5, color: $r('app.color.border_subtle') })
          }

          Column({ space: 8 }) {
            Text('Pro 核心权益')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
            this.benefit($r('app.media.ic_color'), '全部 40 款 XMAGE / 胶片色卡', '自然、胶片、电影、黑白与自定义强度，实时预览不掉帧')
            this.benefit($r('app.media.ic_monitor'), '双机低延迟监看不限时长', '副机无线取景、远程对焦、镜像与同步倒计时快门')
            this.benefit($r('app.media.ic_verify'), 'HUKS 水印批量导出与验真', '工程照片按项目归档，PC 端可导出验收报告')
            this.benefit($r('app.media.ic_sparkle'), '端侧 2× 超分与主体分割', '照片不出端，无限次处理')
            this.benefit($r('app.media.ic_pose'), '120+ 姿势模板与达标自动拍', '骨骼点相似度评分，对齐即刻释放快门')
          }
          .width('100%')

          Column({ space: 10 }) {
            Text('选择方案')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
            Row({ space: 10 }) {
              ForEach(IapService.PLANS, (plan: IapPlan, idx: number) => {
                Column({ space: 5 }) {
                  Row({ space: 6 }) {
                    Text(plan.title).fontSize(13).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary'))
                    Text(plan.badge)
                      .fontSize(8)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#111111')
                      .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                      .borderRadius(3)
                      .backgroundColor('#FFD60A')
                  }
                  Row({ space: 6 }) {
                    Text(plan.price).fontSize(26).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
                    if (plan.originalPrice.length > 0) {
                      Text(plan.originalPrice)
                        .fontSize(11)
                        .fontColor($r('app.color.text_tertiary'))
                        .decoration({ type: TextDecorationType.LineThrough, color: $r('app.color.text_tertiary') })
                    }
                  }
                  .alignItems(VerticalAlign.Bottom)
                  Text(plan.description).fontSize(9.5).fontColor($r('app.color.text_tertiary')).maxLines(2)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                .padding(14)
                .borderRadius(14)
                .backgroundColor($r('app.color.bg_card'))
                .border({
                  width: this.selected === idx ? 1.6 : 0.5,
                  color: this.selected === idx ? $r('app.color.accent_amber_bright') : $r('app.color.border_subtle')
                })
                .onClick(() => { this.selected = idx; })
              }, (plan: IapPlan) => plan.id)
            }
            .width('100%')
          }
          .width('100%')

          if (this.status.length > 0) {
            Text(this.status)
              .fontSize(11)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .padding(10)
              .borderRadius(8)
              .backgroundColor($r('app.color.bg_card'))
          }

          Button(this.busy ? '正在处理…' : this.store.isPro() ? '已激活 Pro' : IapService.isSupported() ? `立即买断 ${IapService.PLANS[this.selected].price}` : '开启本机 Pro 体验')
            .width('100%')
            .height(48)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.store.isPro() ? $r('app.color.accent_amber') : '#111111')
            .backgroundColor(this.store.isPro() ? $r('app.color.accent_amber_tint') : '#FFD60A')
            .borderRadius(13)
            .enabled(!this.busy && !this.store.isPro())
            .onClick(() => { this.purchase().catch(() => {}); })

          Row({ space: 14 }) {
            Text('恢复购买')
              .fontSize(11.5)
              .fontColor($r('app.color.text_secondary'))
              .onClick(() => { this.restore().catch(() => {}); })
            Text('·').fontSize(11.5).fontColor($r('app.color.text_tertiary'))
            Text('《会员服务协议》')
              .fontSize(11.5)
              .fontColor($r('app.color.text_secondary'))
              .onClick(() => this.getUIContext().getRouter().pushUrl({ url: 'pages/LegalDocPage', params: { docType: 'member' } }))
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)

          Text('会员权益绑定华为账号，换机或重装后可恢复购买；退款按华为应用商店规则处理。')
            .fontSize(9.5)
            .lineHeight(14)
            .fontColor($r('app.color.text_tertiary'))
            .textAlign(TextAlign.Center)
            .padding({ left: 16, right: 16, bottom: 30 })
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
        .padding({ left: 16, right: 16, top: 6, bottom: 24 })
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
