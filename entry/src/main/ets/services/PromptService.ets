import { vibrator } from '@kit.SensorServiceKit';
import { promptAction } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { PromptMode } from '../common/Types';

const LOG_TAG: string = 'ProCamPrompt';
let lastText: string = '';
let lastAt: number = 0;

export class PromptService {
  static async pulse(enabled: boolean, duration: number = 26): Promise<void> {
    if (!enabled) return;
    try {
      await vibrator.startVibration({ type: 'time', duration: duration }, { id: 0, usage: 'notification' });
    } catch (e) {
      hilog.debug(0x0001, LOG_TAG, 'vibration ignored: %{public}s', JSON.stringify(e));
    }
  }

  static async shutter(enabled: boolean): Promise<void> {
    await PromptService.pulse(enabled, 18);
  }

  static async aligned(enabled: boolean): Promise<void> {
    if (!enabled) return;
    await PromptService.pulse(true, 20);
    setTimeout(() => {
      PromptService.pulse(true, 34).catch(() => {});
    }, 90);
  }

  /**
   * 同一条提示 2 秒内只提示一次；语音模式在本构建中用系统 Toast 承接，
   * 正式 HarmonyOS 构建可在同一入口替换为 Core Speech Kit 离线 TTS。
   */
  static notify(text: string, mode: PromptMode, hapticEnabled: boolean): void {
    if (!text) return;
    const now = Date.now();
    if (text === lastText && now - lastAt < 2000) return;
    lastText = text;
    lastAt = now;
    if (mode === 'vibrate') {
      PromptService.pulse(hapticEnabled, 24).catch(() => {});
      return;
    }
    if (mode === 'voice') {
      PromptService.pulse(hapticEnabled, 24).catch(() => {});
      promptAction.showToast({ message: text, duration: 1400 });
    }
  }

  static reset(): void {
    lastText = '';
    lastAt = 0;
  }
}
