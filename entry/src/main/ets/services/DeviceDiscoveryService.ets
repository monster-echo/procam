import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const LOG_TAG: string = 'ProCamDevices';

export interface PeerDevice {
  deviceId: string;
  name: string;
  type: string;
  networkId: string;
  demo: boolean;
}

export class DeviceDiscoveryService {
  static demoDevices(): PeerDevice[] {
    return [
      { deviceId: 'demo_pad', name: 'MatePad Pro 13.2', type: 'tablet', networkId: 'demo', demo: true },
      { deviceId: 'demo_watch', name: 'HUAWEI WATCH 5', type: 'wearable', networkId: 'demo', demo: true }
    ];
  }

  static async discover(): Promise<PeerDevice[]> {
    let manager: distributedDeviceManager.DeviceManager | null = null;
    const out: PeerDevice[] = [];
    try {
      manager = distributedDeviceManager.createDeviceManager('tech.zhongbei.procam');
      const devices = manager.getAvailableDeviceListSync();
      for (let i = 0; i < devices.length; i++) {
        const d = devices[i];
        out.push({
          deviceId: d.deviceId,
          name: d.deviceName,
          type: d.deviceType,
          networkId: d.networkId ? d.networkId : '',
          demo: false
        });
      }
    } catch (e) {
      hilog.debug(0x0001, LOG_TAG, 'device discovery unavailable: %{public}s', JSON.stringify(e));
    } finally {
      if (manager != null) {
        try {
          distributedDeviceManager.releaseDeviceManager(manager);
        } catch (_e) {
          // ignore
        }
      }
    }
    return out;
  }
}
