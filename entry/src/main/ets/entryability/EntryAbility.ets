import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { display, window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../common/Constants';
import { Layout } from '../common/Layout';
import { AppSettings, ThemeMode } from '../common/Types';
import { ThemeManager } from '../services/ThemeManager';

const DOMAIN: number = 0x0001;

export default class EntryAbility extends UIAbility {
  private mainWindow: window.Window | null = null;
  private pendingMenuCode: string = '';

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.pendingMenuCode = this.readMenuCode(want);
    hilog.info(DOMAIN, 'ProCamAbility', 'onCreate menu=%{public}s', this.pendingMenuCode);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    const code = this.readMenuCode(want);
    if (code.length > 0) {
      this.pendingMenuCode = code;
      AppStorage.setOrCreate('procamMenuCode', code);
    }
  }

  private readMenuCode(want: Want): string {
    const raw = want.parameters;
    if (raw === undefined) return '';
    const value = raw['menuCode'];
    if (typeof value === 'string') return value;
    return '';
  }

  private readTheme(): ThemeMode {
    try {
      const store = preferences.getPreferencesSync(this.context, { name: AppConstants.PREFS_NAME });
      const raw = store.getSync('settings_v1', '') as string;
      if (raw.length > 0) {
        const settings = JSON.parse(raw) as AppSettings;
        if (settings.themeMode === 'light' || settings.themeMode === 'dark' || settings.themeMode === 'system') {
          return settings.themeMode;
        }
      }
    } catch (_e) {
      // 首次启动
    }
    return 'system';
  }

  private updateWindowMetrics(win: window.Window): void {
    try {
      const props = win.getWindowProperties();
      const d = display.getDefaultDisplaySync();
      const density = d.densityPixels > 0 ? d.densityPixels : 2;
      const widthVp = props.windowRect.width / density;
      const heightVp = props.windowRect.height / density;
      AppStorage.setOrCreate('windowWidthVp', Math.round(widthVp));
      AppStorage.setOrCreate('windowHeightVp', Math.round(heightVp));
      AppStorage.setOrCreate('currentBreakpoint', Layout.resolve(widthVp));
      AppStorage.setOrCreate('isLandscape', props.windowRect.width > props.windowRect.height);
    } catch (_e) {
      AppStorage.setOrCreate('windowWidthVp', 360);
      AppStorage.setOrCreate('windowHeightVp', 780);
      AppStorage.setOrCreate('currentBreakpoint', 'sm');
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    try {
      this.mainWindow = windowStage.getMainWindowSync();
      ThemeManager.setWindow(this.mainWindow);
      ThemeManager.init(this.context.getApplicationContext(), this.mainWindow);
      ThemeManager.apply(this.readTheme());
      this.updateWindowMetrics(this.mainWindow);
      this.mainWindow.on('windowSizeChange', (_size: window.Size) => {
        if (this.mainWindow != null) {
          this.updateWindowMetrics(this.mainWindow);
        }
      });
    } catch (e) {
      hilog.warn(DOMAIN, 'ProCamAbility', 'window stage setup failed: %{public}s', JSON.stringify(e));
    }

    if (this.pendingMenuCode.length > 0) {
      AppStorage.setOrCreate('procamMenuCode', this.pendingMenuCode);
    }

    setTimeout(() => {
      windowStage.loadContent('pages/Index', (err) => {
        if (err.code) {
          hilog.error(DOMAIN, 'ProCamAbility', 'loadContent failed: %{public}s', JSON.stringify(err));
        }
      });
    }, 180);
  }

  onWindowStageDestroy(): void {
    this.mainWindow = null;
    ThemeManager.setWindow(null);
  }

  onForeground(): void {
    if (this.mainWindow != null) {
      this.updateWindowMetrics(this.mainWindow);
    }
  }
}
