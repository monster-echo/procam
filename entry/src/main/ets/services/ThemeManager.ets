import { common, Configuration, ConfigurationConstant, EnvironmentCallback } from '@kit.AbilityKit';
import { resourceManager } from '@kit.LocalizationKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ThemeMode } from '../common/Types';

export class ThemeManager {
  private static appContext: common.ApplicationContext | null = null;
  private static mainWindow: window.Window | null = null;
  private static effectiveDark: boolean = false;

  static init(appContext: common.ApplicationContext, mainWindow: window.Window | null): void {
    ThemeManager.appContext = appContext;
    ThemeManager.mainWindow = mainWindow;
    try {
      const config = appContext.resourceManager.getConfigurationSync();
      ThemeManager.effectiveDark = config.colorMode === resourceManager.ColorMode.DARK;
      AppStorage.setOrCreate('isDark', ThemeManager.effectiveDark);
    } catch (_e) {
      // Non-fatal
    }
    try {
      const envCallback: EnvironmentCallback = {
        onConfigurationUpdated: (config: Configuration) => {
          ThemeManager.effectiveDark = config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
          AppStorage.setOrCreate('isDark', ThemeManager.effectiveDark);
          if (ThemeManager.mainWindow) {
            ThemeManager.applyCurrentChrome();
          }
        },
        onMemoryLevel: () => {
        }
      };
      appContext.on('environment', envCallback);
    } catch (_e) {
      // Non-fatal in previewer / partial runtime
    }
  }

  static apply(mode: ThemeMode): void {
    const colorMode = mode === 'light'
      ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT
      : mode === 'dark'
        ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK
        : ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    try {
      ThemeManager.appContext?.setColorMode(colorMode);
    } catch (_e) {
      // Non-fatal
    }
    if (mode === 'dark') {
      ThemeManager.effectiveDark = true;
      AppStorage.setOrCreate('isDark', true);
    } else if (mode === 'light') {
      ThemeManager.effectiveDark = false;
      AppStorage.setOrCreate('isDark', false);
    }
    AppStorage.setOrCreate('themeMode', mode);
    ThemeManager.applyCurrentChrome();
  }

  static isDark(): boolean {
    const stored = AppStorage.get<boolean>('isDark');
    return stored === undefined ? ThemeManager.effectiveDark : stored;
  }

  /** 相机主页恒为光学暗房：沉浸式黑色系统栏。 */
  static applyCameraChrome(): void {
    const win = ThemeManager.mainWindow;
    if (!win) return;
    try {
      win.setWindowBackgroundColor('#0A0A0A');
      win.setWindowSystemBarProperties({
        statusBarColor: '#0A0A0A',
        statusBarContentColor: '#FFFFFF',
        navigationBarColor: '#0A0A0A',
        navigationBarContentColor: '#FFFFFF'
      }).catch(() => {});
    } catch (_e) {
      // Non-fatal
    }
  }

  /** HDS 页面：跟随当前浅色 / 深色主题。 */
  static applyPageChrome(): void {
    const win = ThemeManager.mainWindow;
    if (!win) return;
    const dark = ThemeManager.isDark();
    const bg = dark ? '#000000' : '#F2F2F7';
    const fg = dark ? '#FFFFFF' : '#18181B';
    try {
      win.setWindowBackgroundColor(bg);
      win.setWindowSystemBarProperties({
        statusBarColor: bg,
        statusBarContentColor: fg,
        navigationBarColor: bg,
        navigationBarContentColor: fg
      }).catch(() => {});
    } catch (_e) {
      // Non-fatal
    }
  }

  static applyCurrentChrome(): void {
    ThemeManager.applyPageChrome();
  }

  static setWindow(win: window.Window | null): void {
    ThemeManager.mainWindow = win;
  }

  static setFullScreen(enable: boolean): void {
    const win = ThemeManager.mainWindow;
    if (!win) return;
    try {
      win.setWindowLayoutFullScreen(enable).catch((e: Error) => {
        hilog.debug(0x0001, 'ProCamTheme', 'fullscreen ignored: %{public}s', e.message);
      });
    } catch (_e) {
      // Non-fatal
    }
  }
}
