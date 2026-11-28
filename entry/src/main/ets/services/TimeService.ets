import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { TimeSource } from '../common/Types';

const LOG_TAG: string = 'ProCamTime';

export interface TimeSnapshot {
  ms: number;
  source: TimeSource;
}

interface HeaderLike {
  date?: string;
  Date?: string;
}

export class TimeService {
  static local(): TimeSnapshot {
    return { ms: Date.now(), source: 'LOCAL' };
  }

  /**
   * 工程水印的时间应当尽量可信：网络可用时读取权威站点的 Date 响应头，
   * 失败则诚实退回系统时间，并在水印元数据里标注 LOCAL。
   */
  static async resolve(networkEnabled: boolean): Promise<TimeSnapshot> {
    if (!networkEnabled) return TimeService.local();
    let request: http.HttpRequest | null = null;
    try {
      request = http.createHttp();
      const response = await request.request('https://www.huawei.com/', {
        method: http.RequestMethod.HEAD,
        connectTimeout: 2200,
        readTimeout: 2200,
        usingCache: false
      });
      if (response.responseCode >= 200 && response.responseCode < 400) {
        const header = response.header as HeaderLike;
        const raw = header.date ? header.date : header.Date;
        if (raw) {
          const parsed = Date.parse(raw);
          if (!Number.isNaN(parsed) && Math.abs(parsed - Date.now()) < 86400000) {
            return { ms: parsed, source: 'NETWORK' };
          }
        }
      }
      return TimeService.local();
    } catch (e) {
      hilog.debug(0x0001, LOG_TAG, 'network time unavailable: %{public}s', JSON.stringify(e));
      return TimeService.local();
    } finally {
      try {
        request?.destroy();
      } catch (_e) {
        // ignore
      }
    }
  }
}
