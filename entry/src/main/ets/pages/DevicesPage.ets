import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { NavHeaderBar } from '../components/Hds';
import { DeviceDiscoveryService, PeerDevice } from '../services/DeviceDiscoveryService';
import { PermissionService } from '../services/PermissionService';
import { ThemeManager } from '../services/ThemeManager';

@Entry
@ComponentV2
struct DevicesPage {
  @Local peers: PeerDevice[] = DeviceDiscoveryService.demoDevices();
  @Local discovering: boolean = false;
  @Local granted: boolean = false;

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    this.refreshPermission();
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private async refreshPermission(): Promise<void> {
    if (this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.granted = await PermissionService.isGranted(ctx, 'ohos.permission.DISTRIBUTED_DATASYNC');
  }

  private async discover(): Promise<void> {
    if (this.getUIContext().getHostContext() == null) return;
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.discovering = true;
    this.granted = await PermissionService.ensureDistributed(ctx);
    const found = await DeviceDiscoveryService.discover();
    this.peers = found.length > 0 ? found.concat(DeviceDiscoveryService.demoDevices()) : DeviceDiscoveryService.demoDevices();
    this.discovering = false;
    promptAction.showToast({ message: found.length > 0 ? `发现 ${found.length} 台同账号设备` : '未发现真实设备，展示本机演示设备' });
  }

  private openMonitor(peer: PeerDevice): void {
    this.getUIContext().getRouter().pushUrl({ url: 'pages/MonitorPage', params: { peerName: peer.name } });
  }

  build() {
    Column() {
      NavHeaderBar({
        title: '多设备协同',
        subtitle: '同账号可信设备 · 点对点监看',
        rightLabel: '发现',
        onBack: () => this.getUIContext().getRouter().back(),
        onRight: () => { this.discover().catch(() => {}); }
      })

      Scroll() {
        Column({ space: 12 }) {
          Row({ space: 10 }) {
            Stack() {
              Image($r('app.media.ic_monitor')).width(24).height(24).fillColor($r('app.color.accent_amber'))
            }
            .width(50)
            .height(50)
            .borderRadius(14)
            .backgroundColor($r('app.color.accent_amber_tint'))
            Column({ space: 3 }) {
              Text(this.granted ? '分布式协同已授权' : '需要分布式数据协同权限')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
              Text('同账号、同局域网、开启蓝牙与 Wi-Fi 后可发现设备')
                .fontSize(10.5)
                .fontColor($r('app.color.text_secondary'))
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(14)
          .borderRadius(14)
          .backgroundColor($r('app.color.bg_card'))

          ForEach(this.peers, (peer: PeerDevice) => {
            Row({ space: 12 }) {
              Stack() {
                Image(peer.type === 'wearable' ? $r('app.media.ic_watch') : $r('app.media.ic_monitor'))
                  .width(20)
                  .height(20)
                  .fillColor($r('app.color.text_secondary'))
              }
              .width(42)
              .height(42)
              .borderRadius(12)
              .backgroundColor($r('app.color.fill_subtle'))
              Column({ space: 2 }) {
                Text(peer.name).fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary'))
                Text(peer.demo ? '本机演示 · 真实设备需同账号发现' : '同账号可信设备')
                  .fontSize(10)
                  .fontColor($r('app.color.text_tertiary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Text(peer.type === 'wearable' ? '遥控' : '监看')
                .fontSize(11)
                .fontColor(peer.type === 'wearable' ? $r('app.color.text_secondary') : $r('app.color.signal_green'))
              Image($r('app.media.ic_chevron_right')).width(16).height(16).fillColor($r('app.color.text_tertiary'))
            }
            .width('100%')
            .padding(12)
            .borderRadius(12)
            .backgroundColor($r('app.color.bg_card'))
            .onClick(() => {
              if (peer.type === 'wearable') {
                promptAction.showToast({ message: '手表快门已就绪，可在手表端触发' });
              } else {
                this.openMonitor(peer);
              }
            })
          }, (peer: PeerDevice) => peer.deviceId)

          Button(this.discovering ? '正在发现…' : '发现同账号设备')
            .width('100%')
            .height(44)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.accent_amber_ink'))
            .backgroundColor($r('app.color.accent_amber_bright'))
            .borderRadius(11)
            .enabled(!this.discovering)
            .onClick(() => { this.discover().catch(() => {}); })

          Text('双机监看在本机 OpenHarmony 构建中以完整 UI 演示呈现；正式 HarmonyOS 版本通过分布式软总线 + AVCodec H.265 硬编推流，端到端延迟目标 ≤ 200ms。')
            .fontSize(10)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 2, right: 2, bottom: 24 })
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
