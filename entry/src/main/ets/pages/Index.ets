import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../common/Constants';
import { Formatters } from '../common/Formatters';
import { Layout, BreakpointType } from '../common/Layout';
import {
  AppSettings,
  CaptureMode,
  ColorCardPreset,
  CompositionGuidance,
  GridMode,
  LocationSnapshot,
  PosePreset,
  ProjectRecord,
  SettingsPatch,
  ToneOption,
  WatermarkTemplate,
  ZoomOption
} from '../common/Types';
import { GridOverlay } from '../components/GridOverlay';
import { HdsRow, SectionLabel, SheetHeader, ToggleRow } from '../components/Hds';
import { Onboarding } from '../components/Onboarding';
import { PoseMini } from '../components/PoseMini';
import { PrivacyDialog } from '../components/PrivacyDialog';
import { WatermarkOverlay } from '../components/WatermarkOverlay';
import { AppStore } from '../services/AppStore';
import { CaptureService } from '../services/CaptureService';
import { ColorCardLibrary } from '../services/ColorCardLibrary';
import { DeviceDiscoveryService, PeerDevice } from '../services/DeviceDiscoveryService';
import { IapService } from '../services/IapService';
import { LocationService } from '../services/LocationService';
import { PermissionService } from '../services/PermissionService';
import { PoseLibrary } from '../services/PoseLibrary';
import { PromptService } from '../services/PromptService';
import { ThemeManager } from '../services/ThemeManager';
import { TimeService, TimeSnapshot } from '../services/TimeService';

interface ModeItem {
  id: CaptureMode;
  label: string;
}

const MODES: ModeItem[] = [
  { id: 'composition', label: '构图' },
  { id: 'pose', label: '姿势' },
  { id: 'color', label: '色卡' },
  { id: 'pro', label: '专业' },
  { id: 'watermark', label: '水印' }
];

@Entry
@ComponentV2
struct Index {
  @Local store: AppStore = AppStore.getInstance();
  @Local mode: CaptureMode = 'composition';
  @Local gridMode: GridMode = 'thirds';
  @Local toneId: string = 'original';
  @Local toneIntensity: number = 0.85;
  @Local zoomLabel: string = '1x';
  @Local panRatioX: number = -0.06;
  @Local panRatioY: number = 0;
  @Local aligned: boolean = false;
  @Local settled: boolean = false;
  @Local score: number = 64;
  @Local hint: string = '向右半步 · 留出头顶';
  @Local horizonAngle: number = 1.2;
  @Local poseId: string = 'pose_stand_side';
  @Local poseCategory: string = '全部';
  @Local filterCategory: string = '全部';
  @Local focusX: number = 0;
  @Local focusY: number = 0;
  @Local focusVisible: boolean = false;
  @Local flash: boolean = false;
  @Local shutterPressed: boolean = false;
  @Local capturing: boolean = false;
  @Local captureMode: boolean = false;
  @Local mirrored: boolean = false;
  @Local popThumb: boolean = false;
  @Local now: number = Date.now();
  @Local clockOffset: number = 0;
  @Local timeSource: string = 'LOCAL';
  @Local location: LocationSnapshot = LocationService.fallback(null);
  @Local shortCode: string = 'PC-8F3A-91C2';
  @Local latestSignatureType: string = 'HUKS';
  @Local albumCount: number = 0;
  @Local windowWidth: number = 360;
  @Local breakpoint: BreakpointType = 'sm';
  @Local isDark: boolean = false;
  @Local viewW: number = 360;
  @Local viewH: number = 500;
  @Local showSettings: boolean = false;
  @Local settingsPage: string = 'root';
  @Local showPose: boolean = false;
  @Local showFilters: boolean = false;
  @Local showWatermarkSheet: boolean = false;
  @Local showCollab: boolean = false;
  @Local showProPanel: boolean = false;
  @Local proEv: number = 0;
  @Local proIso: number = 0;
  @Local proShutter: number = 3;
  @Local proWb: number = 2;
  @Local proFocus: number = 50;
  @Local showPrivacy: boolean = false;
  @Local showOnboarding: boolean = false;
  @Local toastText: string = '';
  @Local permCamera: boolean = false;
  @Local permLocation: boolean = false;
  @Local permDistributed: boolean = false;
  @Local peers: PeerDevice[] = DeviceDiscoveryService.demoDevices();
  @Local discovering: boolean = false;
  @Local feedbackCategory: number = 0;
  @Local feedbackText: string = '';
  @Local ready: boolean = false;

  private context: common.UIAbilityContext | null = null;
  private clockTimer: number = -1;
  private focusTimer: number = -1;
  private toastTimer: number = -1;
  private settleTimer: number = -1;
  private autoShotTimer: number = -1;
  private wasAligned: boolean = false;
  private autoShotGuard: boolean = false;
  private lastHint: string = '';
  private panStartX: number = 0;
  private panStartY: number = 0;

  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    if (this.context == null) {
      this.ready = true;
      return;
    }
    ThemeManager.applyCameraChrome();
    this.resolveWindowWidth();
    this.clockTimer = setInterval(() => {
      this.now = Date.now() + this.clockOffset;
      if (this.ready) this.consumeIntent();
    }, 1000);
    this.init().catch((e: Error) => {
      hilog.error(0x0001, 'ProCamIndex', 'init failed: %{public}s', e.message);
      this.ready = true;
    });
  }

  aboutToDisappear(): void {
    if (this.clockTimer >= 0) clearInterval(this.clockTimer);
    if (this.focusTimer >= 0) clearTimeout(this.focusTimer);
    if (this.toastTimer >= 0) clearTimeout(this.toastTimer);
    if (this.settleTimer >= 0) clearTimeout(this.settleTimer);
    if (this.autoShotTimer >= 0) clearTimeout(this.autoShotTimer);
  }

  onPageShow(): void {
    ThemeManager.applyCameraChrome();
    if (this.ready) {
      this.syncFromStore();
      this.consumeIntent();
    }
  }

  private async init(): Promise<void> {
    if (this.context == null) return;
    await this.store.init(this.context);
    this.syncFromStore();
    this.isDark = ThemeManager.isDark();
    this.showPrivacy = !this.store.settings.privacyAccepted;
    this.showOnboarding = this.store.settings.privacyAccepted && !this.store.settings.onboardingDone;
    await this.refreshTimeAndLocation();
    this.consumeIntent();
    this.ready = true;
  }

  private syncFromStore(): void {
    const s = this.store.settings;
    this.mode = s.captureMode;
    this.gridMode = s.gridMode;
    this.toneId = s.toneId;
    this.poseId = s.poseId;
    this.zoomLabel = s.zoomLabel;
    this.albumCount = this.store.photos.length;
    const latest = this.store.photos.length > 0 ? this.store.photos[0] : null;
    if (latest != null && latest.tamperProof != null) {
      this.shortCode = latest.tamperProof.shortCode;
      this.latestSignatureType = latest.tamperProof.signatureType;
    }
    this.recomputeGuidance();
  }

  private resolveWindowWidth(): void {
    try {
      // 以窗口宽度为准；display 密度换算在 EntryAbility 中完成。
      const widthVp = AppStorage.get<number>('windowWidthVp');
      if (widthVp !== undefined && widthVp > 0) {
        this.windowWidth = widthVp;
      } else {
        this.windowWidth = 360;
      }
    } catch (_e) {
      this.windowWidth = 360;
    }
    this.breakpoint = Layout.resolve(this.windowWidth);
  }

  private wide(): boolean {
    return this.windowWidth >= 840;
  }

  private contextOrNull(): common.UIAbilityContext | null {
    return this.context;
  }

  private activeZoom(): ZoomOption {
    for (let i = 0; i < AppConstants.ZOOMS.length; i++) {
      if (AppConstants.ZOOMS[i].label === this.zoomLabel) return AppConstants.ZOOMS[i];
    }
    return AppConstants.ZOOMS[1];
  }

  private activePose(): PosePreset {
    return PoseLibrary.byId(this.poseId);
  }

  private activeTone(): ColorCardPreset {
    return ColorCardLibrary.byId(this.toneId);
  }

  private activeTemplate(): WatermarkTemplate {
    return this.store.currentTemplate();
  }

  private activeProject(): ProjectRecord {
    return this.store.currentProject();
  }

  private matrix(): number[] {
    return ColorCardLibrary.matrixFor(this.toneId, this.toneIntensity);
  }

  private gridLabel(): string {
    for (let i = 0; i < AppConstants.GRID_OPTIONS.length; i++) {
      if (AppConstants.GRID_OPTIONS[i].mode === this.gridMode) return AppConstants.GRID_OPTIONS[i].label;
    }
    return '三分';
  }

  private toneLabel(): string {
    return this.activeTone().name;
  }

  private promptLabel(): string {
    const p = this.store.settings.promptMode;
    return p === 'off' ? '关闭' : p === 'voice' ? '语音' : '振动';
  }

  private memberLabel(): string {
    const m = this.store.settings.membership;
    return m === 'team' ? '团队年版' : m === 'pro' ? 'ProCam Pro' : '免费版';
  }

  private isPro(): boolean {
    return this.store.isPro();
  }

  private latestUri(): string {
    if (this.store.photos.length === 0) return '';
    return `file://${this.store.photos[0].filePath}`;
  }

  private nowTimeText(): string {
    return Formatters.dateTime(this.now);
  }

  private coordinateText(): string {
    return LocationService.coordinateText(this.location);
  }

  private scoreColor(): string {
    if (this.aligned) return '#30D158';
    if (this.score >= 80) return '#FFD60A';
    return 'rgba(255,255,255,0.7)';
  }

  private fs(base: number): number {
    return this.store.settings.largeTextMode ? base * 1.18 : base;
  }

  private async refreshTimeAndLocation(): Promise<void> {
    const time = await TimeService.resolve(this.store.settings.networkTimeEnabled);
    this.clockOffset = time.ms - Date.now();
    this.timeSource = time.source;
    this.now = time.ms;
    if (this.context != null) {
      this.location = await LocationService.resolve(this.context, this.activeProject(), this.store.settings.locationEnabled);
    }
    this.watermarkFallbackCode();
  }

  private watermarkFallbackCode(): void {
    if (this.shortCode.length === 0 || this.shortCode === 'PC-——-——') {
      this.shortCode = 'PC-8F3A-91C2';
    }
  }

  private buildGuidance(): CompositionGuidance {
    const sx = 0.5 + this.panRatioX;
    const sy = 0.45 + this.panRatioY;
    return {
      timestamp: Date.now(),
      subjectDetected: true,
      score: this.score,
      isAligned: this.aligned,
      directionHint: this.hint,
      hintText: this.hint,
      horizonAngleDeg: this.horizonAngle,
      subjectX: sx,
      subjectY: sy,
      targetX: 0.666,
      targetY: 0.38
    };
  }

  private recomputeGuidance(): void {
    const sx = 0.5 + this.panRatioX;
    const sy = 0.45 + this.panRatioY;
    const dx = 0.666 - sx;
    const dy = 0.38 - sy;
    const dist = Math.sqrt(dx * dx + dy * dy);
    const was = this.aligned;
    this.aligned = dist < 0.052;
    let base = Math.round(98 - dist * 210);
    if (this.mode === 'pose') {
      base = PoseLibrary.scoreFor(this.poseId, base, dist);
    }
    this.score = Math.max(32, Math.min(99, base));
    this.horizonAngle = this.aligned ? 0 : (this.panRatioX * 8);
    if (this.aligned) {
      this.hint = '对齐 · 保持呼吸';
    } else if (dx > 0.045) {
      this.hint = `向右半步 · ${dy > 0.06 ? '降低机位' : dy < -0.06 ? '抬高机位' : '留出头顶'}`;
    } else if (dx < -0.045) {
      this.hint = `向左半步 · ${dy > 0.06 ? '降低机位' : dy < -0.06 ? '抬高机位' : '留出头顶'}`;
    } else if (dy > 0.06) {
      this.hint = '降低机位 · 留出头顶';
    } else if (dy < -0.06) {
      this.hint = '抬高机位 · 收一点下巴';
    } else {
      this.hint = '保持 · 呼吸';
    }
    if (this.aligned && !was) {
      PromptService.aligned(this.store.settings.hapticEnabled).catch(() => {});
      if (this.settleTimer >= 0) clearTimeout(this.settleTimer);
      this.settleTimer = setTimeout(() => {
        this.settled = true;
      }, 1000);
      if ((this.store.settings.autoShutter || (this.mode === 'pose' && this.store.settings.poseAutoCapture)) && !this.autoShotGuard) {
        this.autoShotGuard = true;
        if (this.autoShotTimer >= 0) clearTimeout(this.autoShotTimer);
        this.autoShotTimer = setTimeout(() => {
          this.fireShutter().catch(() => {});
        }, 340);
      }
    }
    if (!this.aligned) {
      this.settled = false;
      this.autoShotGuard = false;
      if (this.hint !== this.lastHint) {
        this.lastHint = this.hint;
        PromptService.notify(this.hint, this.store.settings.promptMode, this.store.settings.hapticEnabled);
      }
    }
    this.wasAligned = this.aligned;
  }

  private alignNow(): void {
    if (this.aligned) {
      animateTo({ duration: 420, curve: Curve.Friction }, () => {
        this.panRatioX = -0.06;
        this.panRatioY = 0;
      });
      this.recomputeGuidance();
      this.showToast('已重置构图');
      return;
    }
    PromptService.pulse(this.store.settings.hapticEnabled, 24).catch(() => {});
    animateTo({ duration: 460, curve: Curve.Friction }, () => {
      this.panRatioX = 0.166;
      this.panRatioY = -0.07;
    });
    this.recomputeGuidance();
  }

  private snapIfClose(): void {
    const dx = 0.666 - (0.5 + this.panRatioX);
    const dy = 0.38 - (0.45 + this.panRatioY);
    const dist = Math.sqrt(dx * dx + dy * dy);
    if (dist < 0.075) {
      animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.panRatioX = 0.166;
        this.panRatioY = -0.07;
      });
    }
    this.recomputeGuidance();
  }

  private handleTap(x: number, y: number): void {
    this.focusX = x;
    this.focusY = y;
    this.focusVisible = true;
    PromptService.pulse(this.store.settings.hapticEnabled, 14).catch(() => {});
    if (this.focusTimer >= 0) clearTimeout(this.focusTimer);
    this.focusTimer = setTimeout(() => {
      this.focusVisible = false;
    }, 1250);
    this.recomputeGuidance();
  }

  private showToast(text: string): void {
    this.toastText = text;
    if (this.toastTimer >= 0) clearTimeout(this.toastTimer);
    this.toastTimer = setTimeout(() => {
      this.toastText = '';
    }, 1900);
  }

  private async ensureLocation(): Promise<void> {
    if (this.context == null) return;
    const granted = await PermissionService.ensureLocation(this.context);
    if (granted) {
      this.location = await LocationService.resolve(this.context, this.activeProject(), true);
      await this.store.updateSettings({ locationEnabled: true });
      this.showToast('定位已就绪');
    } else {
      await this.store.updateSettings({ locationEnabled: false });
      this.showToast('未授权定位，已改用手填地址');
    }
  }

  private async cycleGrid(): Promise<void> {
    const list = AppConstants.GRID_OPTIONS;
    let idx = 0;
    for (let i = 0; i < list.length; i++) {
      if (list[i].mode === this.gridMode) idx = i;
    }
    const next = list[(idx + 1) % list.length];
    this.gridMode = next.mode;
    await this.store.updateSettings({ gridMode: next.mode });
  }

  private async setMode(mode: CaptureMode): Promise<void> {
    this.mode = mode;
    await this.store.updateSettings({ captureMode: mode });
    if (mode === 'pose' && !this.showPose) {
      this.showPose = true;
    }
    if (mode === 'color' && !this.showFilters) {
      this.showFilters = true;
    }
    if (mode === 'watermark') {
      this.showWatermarkSheet = true;
    }
    if (mode === 'pro') {
      this.showProPanel = true;
    }
    this.recomputeGuidance();
  }

  private async setZoom(opt: ZoomOption): Promise<void> {
    this.zoomLabel = opt.label;
    await this.store.updateSettings({ zoomLabel: opt.label });
    PromptService.pulse(this.store.settings.hapticEnabled, 12).catch(() => {});
  }

  private async setTone(id: string, closeSheet: boolean = false): Promise<void> {
    this.toneId = id;
    await this.store.updateSettings({ toneId: id });
    if (closeSheet) this.showToast(`已切换 · ${this.activeTone().name}`);
  }

  private async pickPose(pose: PosePreset): Promise<void> {
    if (pose.isProOnly && !this.isPro()) {
      this.showToast('该姿势属于 Pro 姿势包');
      return;
    }
    this.poseId = pose.id;
    this.mode = 'pose';
    await this.store.updateSettings({ captureMode: 'pose', poseId: pose.id });
    this.showPose = false;
    this.showToast(`姿势 · ${pose.name}`);
    this.recomputeGuidance();
  }

  private async toggleWatermark(): Promise<void> {
    const next = !this.store.settings.watermarkEnabled;
    await this.store.updateSettings({ watermarkEnabled: next });
    this.showToast(next ? '防伪水印已开启' : '防伪水印已关闭');
    PromptService.pulse(this.store.settings.hapticEnabled, 16).catch(() => {});
  }

  private async setProject(project: ProjectRecord): Promise<void> {
    await this.store.updateSettings({ currentProjectId: project.id });
    if (this.context != null) {
      this.location = await LocationService.resolve(this.context, project, this.store.settings.locationEnabled);
    }
    this.showToast(`项目 · ${project.name}`);
  }

  private async setTemplate(template: WatermarkTemplate): Promise<void> {
    if (template.isProOnly && !this.isPro()) {
      this.showToast('该模板属于 Pro 水印包');
      return;
    }
    await this.store.updateSettings({ watermarkTemplateId: template.id, watermarkEnabled: true });
    this.showToast(`水印 · ${template.name}`);
  }

  private async togglePromptMode(): Promise<void> {
    const p = this.store.settings.promptMode;
    const next = p === 'vibrate' ? 'voice' : p === 'voice' ? 'off' : 'vibrate';
    await this.store.updateSettings({ promptMode: next });
    this.showToast(next === 'off' ? '提示已关闭' : next === 'voice' ? '语音提示（设备支持时）' : '振动提示');
  }

  private async applyTheme(dark: boolean): Promise<void> {
    ThemeManager.apply(dark ? 'dark' : 'light');
    this.isDark = dark;
    await this.store.updateSettings({ themeMode: dark ? 'dark' : 'light' });
    ThemeManager.applyCameraChrome();
  }

  private openDoc(key: string): void {
    this.showSettings = false;
    setTimeout(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/LegalDocPage', params: { docType: key } });
    }, 120);
  }

  private async fireShutter(): Promise<void> {
    if (this.capturing || this.context == null) return;
    this.capturing = true;
    this.shutterPressed = true;
    this.flash = true;
    PromptService.shutter(this.store.settings.hapticEnabled).catch(() => {});
    this.captureMode = true;
    setTimeout(() => {
      this.flash = false;
    }, 90);
    let pixelMap: image.PixelMap | null = null;
    let usedFallback = false;
    try {
      await new Promise<void>((resolve) => setTimeout(() => resolve(), 90));
      pixelMap = await this.getUIContext().getComponentSnapshot().get('procam_viewfinder_capture');
    } catch (e) {
      hilog.warn(0x0001, 'ProCamIndex', 'snapshot failed: %{public}s', JSON.stringify(e));
    }
    if (pixelMap == null) {
      try {
        pixelMap = await CaptureService.fallbackPixelMap(this.context);
        usedFallback = true;
      } catch (e) {
        this.capturing = false;
        this.captureMode = false;
        this.shutterPressed = false;
        this.showToast('快照生成失败，请重试');
        return;
      }
    }
    try {
      const time: TimeSnapshot = { ms: this.now, source: this.timeSource === 'NETWORK' ? 'NETWORK' : 'LOCAL' };
      const outcome = await CaptureService.capture(this.context, {
        pixelMap: pixelMap,
        mode: this.mode,
        toneId: this.toneId,
        toneName: this.toneNameForProof(),
        project: this.activeProject(),
        template: this.activeTemplate(),
        guidance: this.buildGuidance(),
        poseId: this.poseId,
        location: this.location,
        time: time,
        watermarkVisible: this.store.settings.watermarkEnabled && !usedFallback
      });
      if (outcome.success && outcome.photo != null) {
        this.albumCount = this.store.photos.length;
        this.popThumb = true;
        setTimeout(() => {
          this.popThumb = false;
        }, 340);
        if (outcome.photo.tamperProof != null) {
          this.shortCode = outcome.photo.tamperProof.shortCode;
          this.latestSignatureType = outcome.photo.tamperProof.signatureType;
        }
        this.showToast(usedFallback ? '快照不可用，已保存演示画面' : outcome.message);
      } else {
        this.showToast(outcome.message);
      }
    } catch (e) {
      hilog.error(0x0001, 'ProCamIndex', 'capture failed: %{public}s', JSON.stringify(e));
      this.showToast('拍摄处理失败，请重试');
    } finally {
      try {
        if (pixelMap != null) pixelMap.release();
      } catch (_e) {
        // ignore
      }
      this.captureMode = false;
      this.shutterPressed = false;
      this.capturing = false;
      this.flash = false;
    }
  }

  private toneNameForProof(): string {
    return this.activeTone().name;
  }

  private consumeIntent(): void {
    if (this.showPrivacy || this.showOnboarding) return;
    const code = AppStorage.get<string>('procamMenuCode');
    if (code === undefined || code.length === 0) return;
    AppStorage.setOrCreate('procamMenuCode', '');
    setTimeout(() => {
      if (code === 'watermark') {
        this.store.updateSettings({ watermarkEnabled: true, captureMode: 'watermark' }).catch(() => {});
        this.mode = 'watermark';
        this.showWatermarkSheet = true;
      } else if (code === 'verify') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/VerifyPage' });
      } else if (code === 'monitor') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/MonitorPage' });
      } else if (code === 'grid') {
        this.cycleGrid().catch(() => {});
      } else if (code === 'color') {
        this.showFilters = true;
      }
    }, 260);
  }

  private async discoverDevices(): Promise<void> {
    if (this.context == null) return;
    this.discovering = true;
    const granted = await PermissionService.ensureDistributed(this.context);
    if (!granted) {
      this.showToast('未授权分布式协同，展示本机演示设备');
    }
    const found = await DeviceDiscoveryService.discover();
    this.peers = found.length > 0 ? found.concat(DeviceDiscoveryService.demoDevices()) : DeviceDiscoveryService.demoDevices();
    this.discovering = false;
  }

  private openMonitor(peer: PeerDevice): void {
    this.showCollab = false;
    setTimeout(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/MonitorPage', params: { peerName: peer.name } });
    }, 120);
  }

  private async openPermissions(): Promise<void> {
    this.settingsPage = 'permissions';
    if (this.context != null) {
      this.permCamera = await PermissionService.isGranted(this.context, 'ohos.permission.CAMERA');
      this.permLocation = await PermissionService.isGranted(this.context, 'ohos.permission.LOCATION');
      this.permDistributed = await PermissionService.isGranted(this.context, 'ohos.permission.DISTRIBUTED_DATASYNC');
    }
  }

  private async exportBackup(): Promise<void> {
    const path = await this.store.exportBackup();
    if (path.length > 0) {
      this.showToast(`已导出加密备份 · ${path.substring(path.lastIndexOf('/') + 1)}`);
    } else {
      this.showToast('备份导出失败');
    }
  }

  private confirmWipe(): void {
    promptAction.showDialog({
      title: '抹除全部本地数据',
      message: '将清空本机保存的拍摄记录、水印配置与签名密钥，此操作不可撤销。',
      buttons: [
        { text: '取消', color: '#71717A' },
        { text: '确认抹除', color: '#FF3B30' }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.store.wipeAll().then(() => {
          this.albumCount = 0;
          this.shortCode = 'PC-——-——';
          this.showToast('已抹除本地数据');
        });
      }
    }).catch(() => {});
  }

  private submitFeedback(): void {
    if (this.feedbackText.trim().length === 0) {
      this.showToast('请先写下反馈内容');
      return;
    }
    this.store.updateSettings({ feedbackCount: this.store.settings.feedbackCount + 1 }).then(() => {
      this.feedbackText = '';
      this.settingsPage = 'root';
      this.showToast('反馈已收到，感谢你帮助 ProCam 变得更好');
    });
  }

  private openPro(): void {
    this.showSettings = false;
    setTimeout(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/MembershipPage' });
    }, 120);
  }

  private openVerify(): void {
    this.showWatermarkSheet = false;
    setTimeout(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/VerifyPage' });
    }, 120);
  }

  private openProjects(): void {
    this.showWatermarkSheet = false;
    setTimeout(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/ProjectsPage' });
    }, 120);
  }

  private openWatermarkEditor(): void {
    this.showWatermarkSheet = false;
    setTimeout(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/WatermarkEditorPage' });
    }, 120);
  }

  @Builder
  toolButton(icon: Resource, active: boolean, dot: boolean, onTap: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      Image(icon)
        .width(18)
        .height(18)
        .fillColor(active ? '#FFD60A' : '#FAFAFA')
      if (dot) {
        Row()
          .width(6)
          .height(6)
          .borderRadius(3)
          .backgroundColor('#30D158')
          .margin({ top: -1, right: -1 })
      }
    }
    .width(36)
    .height(36)
    .borderRadius(18)
    .backgroundColor(active ? 'rgba(255,214,10,0.14)' : 'rgba(255,255,255,0.07)')
    .border({ width: 0.5, color: active ? 'rgba(255,214,10,0.32)' : 'rgba(255,255,255,0.10)' })
    .onClick(() => onTap())
  }

  @Builder
  topBar() {
    Row() {
      Row({ space: 8 }) {
        this.toolButton($r('app.media.ic_grid'), this.gridMode !== 'off', false, () => {
          this.cycleGrid().catch(() => {});
        })
        this.toolButton($r('app.media.ic_watermark'), this.store.settings.watermarkEnabled, false, () => {
          this.toggleWatermark().catch(() => {});
        })
      }

      Blank()

      Row({ space: 8 }) {
        this.toolButton($r('app.media.ic_monitor'), false, true, () => {
          this.showCollab = true;
        })
        this.toolButton($r('app.media.ic_settings'), false, false, () => {
          this.settingsPage = 'root';
          this.showSettings = true;
        })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
  }

  @Builder
  telemetry() {
    Row() {
      Row({ space: 6 }) {
        Text(this.activeZoom().focal)
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FAFAFA')
          .fontFamily('monospace')
        Text('·').fontSize(11.5).fontColor('rgba(255,255,255,0.38)')
        Text(this.activeZoom().aperture)
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FAFAFA')
          .fontFamily('monospace')
        Text('·').fontSize(11.5).fontColor('rgba(255,255,255,0.38)')
        Text('1/250').fontSize(11.5).fontColor('rgba(255,255,255,0.55)').fontFamily('monospace')
        Text('·').fontSize(11.5).fontColor('rgba(255,255,255,0.38)')
        Text(this.gridLabel()).fontSize(11.5).fontColor('rgba(255,255,255,0.55)')
        Text('·').fontSize(11.5).fontColor('rgba(255,255,255,0.38)')
        Text('DEMO').fontSize(9).fontColor('rgba(255,255,255,0.32)').fontFamily('monospace')
      }

      Blank()

      Row({ space: 5 }) {
        Image($r('app.media.ic_lock'))
          .width(12)
          .height(12)
          .fillColor('rgba(255,255,255,0.55)')
          .accessibilityText('端侧处理')
      }
      .onClick(() => {
        this.settingsPage = 'security';
        this.showSettings = true;
      })
    }
    .width('100%')
    .height(26)
    .padding({ left: 20, right: 20 })
  }

  @Builder
  hintPill() {
    if (!this.aligned && (this.mode === 'composition' || this.mode === 'pose')) {
      Row({ space: 5 }) {
        Image(this.hint.indexOf('左') >= 0 ? $r('app.media.ic_arrow_left') : this.hint.indexOf('右') >= 0 ? $r('app.media.ic_arrow_right') : this.hint.indexOf('降低') >= 0 ? $r('app.media.ic_arrow_down') : $r('app.media.ic_arrow_up'))
          .width(11)
          .height(11)
          .fillColor('#FFD60A')
        Text(this.hint)
          .fontSize(10.5)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFD60A')
      }
      .height(24)
      .padding({ left: 9, right: 10 })
      .borderRadius(12)
      .backgroundColor('rgba(10,10,12,0.62)')
      .backdropBlur(8)
      .border({ width: 0.5, color: 'rgba(255,214,10,0.32)' })
    }
  }

  @Builder
  viewfinder() {
    Stack({ alignContent: Alignment.TopStart }) {
      Image($rawfile('demo/scene_gallery.jpg'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .scale({ x: this.mirrored ? -this.activeZoom().scale : this.activeZoom().scale, y: this.activeZoom().scale })
        .translate({ x: this.panRatioX * this.viewW, y: this.panRatioY * this.viewH })
        .colorFilter(this.matrix())

      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [['rgba(0,0,0,0.24)', 0], ['rgba(0,0,0,0)', 0.22], ['rgba(0,0,0,0)', 0.72], ['rgba(0,0,0,0.20)', 1]]
        })

      if (!this.captureMode) {
        GridOverlay({
          mode: this.gridMode,
          panRatioX: this.panRatioX,
          panRatioY: this.panRatioY,
          aligned: this.aligned,
          settled: this.settled,
          showGuidance: this.mode === 'composition' || this.mode === 'pose',
          showSubject: true,
          pose: this.mode === 'pose' || this.gridMode === 'skeleton' ? this.activePose() : null,
          guideColor: '#FFD60A'
        })

        Row()
          .width(44)
          .height(1)
          .backgroundColor('rgba(255,255,255,0.26)')
          .rotate({ angle: this.horizonAngle })
          .position({ x: this.viewW / 2 - 22, y: this.viewH / 2 })
      }

      if (this.focusVisible && !this.captureMode) {
        Stack() {
          Row()
            .width(58)
            .height(58)
            .border({ width: 1.5, color: '#FFD60A' })
            .borderRadius(4)
          Row()
            .width(4)
            .height(4)
            .borderRadius(2)
            .backgroundColor('#FFD60A')
        }
        .width(58)
        .height(58)
        .position({ x: this.focusX - 29, y: this.focusY - 29 })
      }

      if (!this.captureMode) {
        Row() {
          this.hintPill()
          Blank()
          Row({ space: 4 }) {
            Text(`${this.score}`)
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.scoreColor())
              .fontFamily('monospace')
            Text('分')
              .fontSize(9)
              .fontColor('rgba(255,255,255,0.52)')
          }
          .height(24)
          .padding({ left: 8, right: 8 })
          .borderRadius(12)
          .backgroundColor('rgba(10,10,12,0.46)')
          .border({ width: 0.5, color: 'rgba(255,255,255,0.14)' })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 12 })
        .hitTestBehavior(HitTestMode.None)
      }

      Stack({ alignContent: Alignment.BottomEnd }) {
        WatermarkOverlay({
          template: this.activeTemplate(),
          project: this.activeProject(),
          timeText: this.nowTimeText(),
          coordinateText: this.coordinateText(),
          address: this.location.address,
          shortCode: this.shortCode,
          signed: this.store.settings.watermarkEnabled && this.activeTemplate().enableTamperProof,
          visible: this.store.settings.watermarkEnabled,
          qrPayload: `procam://verify?code=${this.shortCode}`,
          compact: true
        })

        if (!this.captureMode) {
          Row({ space: 4 }) {
            Image($r('app.media.ic_focus'))
              .width(11)
              .height(11)
              .fillColor(this.aligned ? '#30D158' : '#FFD60A')
            Text(this.aligned ? '重置' : '对齐')
              .fontSize(10.5)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.aligned ? '#30D158' : '#FFD60A')
          }
          .height(26)
          .padding({ left: 9, right: 10 })
          .margin({ right: 12, bottom: 12 })
          .borderRadius(13)
          .backgroundColor('rgba(10,10,12,0.68)')
          .border({ width: 0.5, color: this.aligned ? 'rgba(48,209,88,0.42)' : 'rgba(255,214,10,0.42)' })
          .onClick(() => this.alignNow())
        }
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.None)

    }
    .id('procam_viewfinder_capture')
    .width('100%')
    .height('100%')
    .borderRadius(20)
    .clip(true)
    .border({ width: 0.5, color: 'rgba(255,255,255,0.12)' })
    .backgroundColor('#111214')
    .onAreaChange((_old: Area, area: Area) => {
      const w = Number(area.width);
      const h = Number(area.height);
      if (w > 0) this.viewW = w;
      if (h > 0) this.viewH = h;
    })
    .onClick((event: ClickEvent) => {
      if (!this.captureMode) this.handleTap(event.x, event.y);
    })
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.All, distance: 2 })
        .onActionStart(() => {
          this.panStartX = this.panRatioX;
          this.panStartY = this.panRatioY;
        })
        .onActionUpdate((event: GestureEvent) => {
          const w = this.viewW > 0 ? this.viewW : 360;
          const h = this.viewH > 0 ? this.viewH : 500;
          this.panRatioX = Math.max(-0.24, Math.min(0.24, this.panStartX + event.offsetX / w));
          this.panRatioY = Math.max(-0.18, Math.min(0.18, this.panStartY + event.offsetY / h));
          this.recomputeGuidance();
        })
        .onActionEnd(() => {
          this.snapIfClose();
        })
    )
  }

  @Builder
  modeRail() {
    Row() {
      ForEach(MODES, (item: ModeItem) => {
        Column({ space: 4 }) {
          Text(item.label)
            .fontSize(this.mode === item.id ? 12 : 11.5)
            .fontWeight(this.mode === item.id ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.mode === item.id ? '#FFD60A' : 'rgba(255,255,255,0.46)')
          Row()
            .width(this.mode === item.id ? 14 : 0)
            .height(2)
            .borderRadius(1)
            .backgroundColor('#FFD60A')
        }
        .layoutWeight(1)
        .onClick(() => {
          this.setMode(item.id).catch(() => {});
        })
      }, (item: ModeItem) => item.id)
    }
    .width('100%')
  }

  @Builder
  zoomRow() {
    Row({ space: 6 }) {
      ForEach(AppConstants.ZOOMS, (opt: ZoomOption) => {
        Text(opt.label)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.zoomLabel === opt.label ? '#FFD60A' : 'rgba(255,255,255,0.55)')
          .width(36)
          .height(24)
          .textAlign(TextAlign.Center)
          .borderRadius(12)
          .backgroundColor(this.zoomLabel === opt.label ? 'rgba(255,214,10,0.16)' : 'rgba(255,255,255,0.08)')
          .border({ width: 0.5, color: this.zoomLabel === opt.label ? 'rgba(255,214,10,0.36)' : Color.Transparent })
          .onClick(() => {
            this.setZoom(opt).catch(() => {});
          })
      }, (opt: ZoomOption) => opt.label)
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  toneRow() {
    Row() {
      ForEach(AppConstants.TONES, (tone: ToneOption) => {
        Text(tone.label)
          .fontSize(11.5)
          .fontWeight(this.toneId === tone.id ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(this.toneId === tone.id ? '#FFD60A' : 'rgba(255,255,255,0.55)')
          .onClick(() => {
            if (this.isPro()) {
              this.setTone(tone.id).catch(() => {});
            } else {
              this.setTone(tone.id).catch(() => {});
            }
          })
      }, (tone: ToneOption) => tone.id)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceEvenly)
  }

  @Builder
  shutterButton() {
    Stack() {
      Row()
        .width(70)
        .height(70)
        .borderRadius(35)
        .border({ width: 3, color: '#FAFAFA' })
      Row()
        .width(56)
        .height(56)
        .borderRadius(28)
        .backgroundColor('#FAFAFA')
        .scale({ x: this.shutterPressed ? 0.86 : 1, y: this.shutterPressed ? 0.86 : 1 })
        .animation({ duration: 120, curve: Curve.EaseOut })
    }
    .width(72)
    .height(72)
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.shutterPressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.shutterPressed = false;
      }
    })
    .onClick(() => {
      this.fireShutter().catch(() => {});
    })
  }

  @Builder
  albumThumb() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Stack() {
        if (this.latestUri().length > 0) {
          Image(this.latestUri())
            .width(48)
            .height(48)
            .objectFit(ImageFit.Cover)
        } else {
          Image($r('app.media.ic_gallery'))
            .width(22)
            .height(22)
            .fillColor('rgba(255,255,255,0.66)')
        }
      }
      .width(48)
      .height(48)
      .borderRadius(10)
      .backgroundColor('#242428')
      .border({ width: 1, color: 'rgba(255,255,255,0.22)' })
      .clip(true)
      .scale({ x: this.popThumb ? 1.08 : 1, y: this.popThumb ? 1.08 : 1 })
      .animation({ duration: 260, curve: Curve.EaseOut })

      if (this.albumCount > 0) {
        Text(`${this.albumCount}`)
          .fontSize(9)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FAFAFA')
          .height(14)
          .padding({ left: 4, right: 4 })
          .borderRadius(4)
          .backgroundColor('rgba(0,0,0,0.72)')
          .margin({ right: 3, bottom: 3 })
      }
    }
    .width(48)
    .height(48)
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/GalleryPage' });
    })
  }

  @Builder
  flipButton() {
    Stack() {
      Image($r('app.media.ic_flip'))
        .width(20)
        .height(20)
        .fillColor('#FAFAFA')
        .rotate({ angle: this.mirrored ? 180 : 0 })
        .animation({ duration: 320, curve: Curve.EaseOut })
    }
    .width(48)
    .height(48)
    .borderRadius(24)
    .backgroundColor('rgba(255,255,255,0.10)')
    .onClick(() => {
      this.mirrored = !this.mirrored;
      this.showToast(this.mirrored ? '前置镜头 · 已镜像' : '后置镜头');
      PromptService.pulse(this.store.settings.hapticEnabled, 14).catch(() => {});
    })
  }

  @Builder
  deck() {
    Column({ space: 10 }) {
      this.modeRail()
      this.zoomRow()
      this.toneRow()
      if (this.mode === 'pose') {
        Row() {
          Text(`姿势 · ${this.activePose().name}`)
            .fontSize(10.5)
            .fontColor('rgba(255,255,255,0.62)')
          Blank()
          Text('换一个')
            .fontSize(10.5)
            .fontColor('#FFD60A')
            .onClick(() => {
              this.showPose = true;
            })
        }
        .width('100%')
        .padding({ left: 4, right: 4 })
        .margin({ top: -3 })
      }
      Row() {
        this.albumThumb()
        this.shutterButton()
        this.flipButton()
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 8, right: 8 })
      .margin({ top: 1 })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 10, bottom: 12 })
    .backgroundColor('#161618')
    .border({ width: { top: 0.5 }, color: 'rgba(255,255,255,0.08)' })
  }

  @Builder
  sidePanel() {
    Scroll() {
      Column({ space: 12 }) {
        Column({ space: 8 }) {
          Row() {
            Column({ space: 2 }) {
              Text(this.activeProject().name)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FAFAFA')
              Text(`${this.store.todayCount(this.activeProject().id)} 张今日 · ${this.memberLabel()}`)
                .fontSize(10.5)
                .fontColor('rgba(255,255,255,0.48)')
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Text(this.store.settings.watermarkEnabled ? 'HUKS' : 'OFF')
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.store.settings.watermarkEnabled ? '#30D158' : 'rgba(255,255,255,0.4)')
              .fontFamily('monospace')
          }
          .width('100%')

          Row({ space: 6 }) {
            Text(this.activeZoom().focal).fontSize(10.5).fontColor('rgba(255,255,255,0.62)').fontFamily('monospace')
            Text('·').fontSize(10.5).fontColor('rgba(255,255,255,0.3)')
            Text(this.activeZoom().aperture).fontSize(10.5).fontColor('rgba(255,255,255,0.62)').fontFamily('monospace')
            Text('·').fontSize(10.5).fontColor('rgba(255,255,255,0.3)')
            Text(this.gridLabel()).fontSize(10.5).fontColor('rgba(255,255,255,0.62)')
            Blank()
            Text(`${this.score} 分`).fontSize(11).fontWeight(FontWeight.Bold).fontColor(this.scoreColor()).fontFamily('monospace')
          }
          .width('100%')
        }
        .width('100%')
        .padding(14)
        .borderRadius(16)
        .backgroundColor('#141416')
        .border({ width: 0.5, color: 'rgba(255,255,255,0.10)' })

        Column({ space: 2 }) {
          ForEach(MODES, (item: ModeItem) => {
            Row({ space: 8 }) {
              Text(item.label)
                .fontSize(13)
                .fontWeight(this.mode === item.id ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.mode === item.id ? '#FFD60A' : 'rgba(255,255,255,0.62)')
              Blank()
              if (this.mode === item.id) {
                Text('●').fontSize(9).fontColor('#FFD60A')
              }
            }
            .width('100%')
            .height(38)
            .padding({ left: 12, right: 12 })
            .borderRadius(10)
            .backgroundColor(this.mode === item.id ? 'rgba(255,214,10,0.10)' : Color.Transparent)
            .onClick(() => {
              this.setMode(item.id).catch(() => {});
            })
          }, (item: ModeItem) => item.id)
        }
        .width('100%')
        .padding(6)
        .borderRadius(14)
        .backgroundColor('#141416')

        Column({ space: 8 }) {
          this.zoomRow()
          this.toneRow()
        }
        .width('100%')
        .padding(12)
        .borderRadius(14)
        .backgroundColor('#141416')

        Row({ space: 8 }) {
          this.albumThumb()
          this.shutterButton()
          this.flipButton()
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceAround)
        .padding({ top: 4, bottom: 4 })

        Column({ space: 1 }) {
          HdsRow({ title: '相册与超分', showIcon: true, icon: $r('app.media.ic_gallery'), onTap: () => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/GalleryPage' });
          } })
          HdsRow({ title: '工程水印', showIcon: true, icon: $r('app.media.ic_watermark'), value: this.activeProject().name, onTap: () => {
            this.showWatermarkSheet = true;
          } })
          HdsRow({ title: '防伪验真', showIcon: true, icon: $r('app.media.ic_verify'), onTap: () => this.openVerify() })
          HdsRow({ title: '双机监看', showIcon: true, icon: $r('app.media.ic_monitor'), onTap: () => {
            this.showCollab = true;
          } })
          HdsRow({ title: '设置', showIcon: true, icon: $r('app.media.ic_settings'), onTap: () => {
            this.settingsPage = 'root';
            this.showSettings = true;
          } })
        }
        .width('100%')
        .borderRadius(16)
        .backgroundColor('#141416')
        .clip(true)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 18 })
    }
      .align(Alignment.Top)
    .width(340)
    .height('100%')
    .backgroundColor('#0E0E10')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  phoneLayout() {
    Column() {
      this.topBar()
      this.telemetry()
      Column() {
        this.viewfinder()
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 10, right: 10, top: 2, bottom: 8 })
      this.deck()
      Stack()
        .width(1)
        .height(1)
        .opacity(0)
        .bindSheet(this.showPrivacy, this.privacySheet(), {
          height: '86%',
          dragBar: true,
          showClose: false,
          preferType: SheetType.BOTTOM,
          backgroundColor: $r('app.color.bg_card')
        })
      Stack()
        .width(1)
        .height(1)
        .opacity(0)
        .bindSheet(this.showOnboarding, this.onboardingSheet(), {
          height: SheetSize.LARGE,
          dragBar: true,
          showClose: false,
          preferType: SheetType.BOTTOM,
          backgroundColor: '#0A0A0A'
        })

    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0A0A0A')
  }

  @Builder
  wideLayout() {
    Row() {
      Column() {
        this.topBar()
        this.telemetry()
        Column() {
          this.viewfinder()
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 20, right: 10, top: 2, bottom: 14 })
        .constraintSize({ maxWidth: 760 })
      }
      .layoutWeight(1)
      .height('100%')
      .alignItems(HorizontalAlign.Center)

      this.sidePanel()
      Stack()
        .width(1)
        .height(1)
        .opacity(0)
        .bindSheet(this.showPrivacy, this.privacySheet(), {
          height: '86%',
          dragBar: true,
          showClose: false,
          preferType: SheetType.BOTTOM,
          backgroundColor: $r('app.color.bg_card')
        })
      Stack()
        .width(1)
        .height(1)
        .opacity(0)
        .bindSheet(this.showOnboarding, this.onboardingSheet(), {
          height: SheetSize.LARGE,
          dragBar: true,
          showClose: false,
          preferType: SheetType.BOTTOM,
          backgroundColor: '#0A0A0A'
        })

    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0A0A0A')
  }

  @Builder
  privacySheet() {
    PrivacyDialog({
      onAccept: () => {
        this.store.acceptPrivacy().then(() => {
          this.showPrivacy = false;
          this.showOnboarding = !this.store.settings.onboardingDone;
          this.refreshTimeAndLocation().catch(() => {});
        });
      },
      onDecline: () => {
        this.context?.terminateSelf().catch(() => {});
      },
      onOpenDoc: (key: string) => this.openDoc(key)
    })
  }

  @Builder
  onboardingSheet() {
    Onboarding({
      onFinish: () => {
        this.store.completeOnboarding().then(() => {
          this.showOnboarding = false;
          this.refreshTimeAndLocation().catch(() => {});
        });
      }
    })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (!this.ready) {
        Column({ space: 10 }) {
          Image($r('app.media.layered_image'))
            .width(74)
            .height(74)
            .borderRadius(18)
          Text('ProCam')
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FAFAFA')
          LoadingProgress()
            .width(24)
            .height(24)
            .color('#FFD60A')
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#0A0A0A')
      } else if (this.wide()) {
        this.wideLayout()
      } else {
        this.phoneLayout()
      }

      if (this.flash) {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor('#FFFFFF')
          .opacity(0.78)
          .hitTestBehavior(HitTestMode.None)
      }

      if (this.toastText.length > 0) {
        Column() {
          Blank()
          Row() {
            Text(this.toastText)
              .fontSize(12.5)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FAFAFA')
          }
          .padding({ left: 16, right: 16, top: 9, bottom: 9 })
          .borderRadius(18)
          .backgroundColor('rgba(28,28,30,0.94)')
          .border({ width: 0.5, color: 'rgba(255,255,255,0.14)' })
          .margin({ bottom: this.wide() ? 24 : 116 })
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.None)
      }

      Stack()
        .width(1)
        .height(1)
        .opacity(0)
        .bindSheet(this.showPrivacy, this.privacySheet(), {
          height: '86%',
          dragBar: true,
          showClose: false,
          preferType: SheetType.BOTTOM,
          backgroundColor: $r('app.color.bg_card')
        })
      Stack()
        .width(1)
        .height(1)
        .opacity(0)
        .bindSheet(this.showOnboarding, this.onboardingSheet(), {
          height: SheetSize.LARGE,
          dragBar: true,
          showClose: false,
          preferType: SheetType.BOTTOM,
          backgroundColor: '#0A0A0A'
        })

    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0A0A0A')
    .onAreaChange((_old: Area, area: Area) => {
      const w = Number(area.width);
      if (w > 0 && Math.abs(w - this.windowWidth) > 4) {
        this.windowWidth = w;
        this.breakpoint = Layout.resolve(w);
      }
    })
    .bindSheet(this.showSettings, this.settingsSheet(), {
      height: SheetSize.LARGE,
      dragBar: true,
      showClose: false,
      preferType: this.wide() ? SheetType.CENTER : SheetType.BOTTOM,
      width: this.wide() ? 640 : undefined,
      backgroundColor: $r('app.color.sheet_bg'),
      onDisappear: () => {
        this.showSettings = false;
        this.settingsPage = 'root';
      }
    })
    .bindSheet(this.showPose, this.poseSheet(), {
      height: SheetSize.LARGE,
      dragBar: true,
      showClose: false,
      preferType: this.wide() ? SheetType.CENTER : SheetType.BOTTOM,
      width: this.wide() ? 680 : undefined,
      backgroundColor: $r('app.color.sheet_bg'),
      onDisappear: () => {
        this.showPose = false;
      }
    })
    .bindSheet(this.showFilters, this.filterSheet(), {
      height: SheetSize.MEDIUM,
      dragBar: true,
      showClose: false,
      preferType: this.wide() ? SheetType.CENTER : SheetType.BOTTOM,
      width: this.wide() ? 680 : undefined,
      backgroundColor: $r('app.color.sheet_bg'),
      onDisappear: () => {
        this.showFilters = false;
      }
    })
    .bindSheet(this.showWatermarkSheet, this.watermarkSheet(), {
      height: SheetSize.MEDIUM,
      dragBar: true,
      showClose: false,
      preferType: this.wide() ? SheetType.CENTER : SheetType.BOTTOM,
      width: this.wide() ? 680 : undefined,
      backgroundColor: $r('app.color.sheet_bg'),
      onDisappear: () => {
        this.showWatermarkSheet = false;
      }
    })
    .bindSheet(this.showProPanel, this.proSheet(), {
      height: SheetSize.MEDIUM,
      dragBar: true,
      showClose: false,
      preferType: this.wide() ? SheetType.CENTER : SheetType.BOTTOM,
      width: this.wide() ? 680 : undefined,
      backgroundColor: $r('app.color.sheet_bg'),
      onDisappear: () => {
        this.showProPanel = false;
      }
    })
    .bindSheet(this.showCollab, this.collabSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      preferType: this.wide() ? SheetType.CENTER : SheetType.BOTTOM,
      width: this.wide() ? 560 : undefined,
      backgroundColor: $r('app.color.sheet_bg'),
      onDisappear: () => {
        this.showCollab = false;
      }
    })

  }

  @Builder
  settingsSheet() {
    Column() {
      if (this.settingsPage === 'root') {
        SheetHeader({ title: '设置', subtitle: '端侧离线处理 · 最小必要权限', onClose: () => { this.showSettings = false; } })
        Scroll() {
          Column() {
            SectionLabel({ text: '会员与服务' })
            Column() {
              HdsRow({
                title: 'ProCam 会员', value: this.memberLabel(), onTap: () => this.openPro()
              })
            }
            .backgroundColor($r('app.color.bg_card')).borderRadius(16).margin({ left: 16, right: 16 })

            SectionLabel({ text: '通用' })
            Column() {
              ToggleRow({
                title: '深色模式', subtitle: '相机暗房恒为深色，仅影响 HDS 面板与相册',
                checked: this.isDark, onChange: (v: boolean) => {
                  this.applyTheme(v).catch(() => {});
                }
              })
              ToggleRow({
                title: '实况窗通知', subtitle: '在状态栏显示监看 / 倒计时状态',
                checked: this.store.settings.liveCapsuleEnabled, onChange: (v: boolean) => {
                  this.store.updateSettings({ liveCapsuleEnabled: v }).catch(() => {});
                }
              })
              ToggleRow({
                title: '自动快门', subtitle: '主体对齐黄金点位时自动释放快门',
                checked: this.store.settings.autoShutter, onChange: (v: boolean) => {
                  this.store.updateSettings({ autoShutter: v }).catch(() => {});
                  this.showToast(v ? '自动快门已开启' : '自动快门已关闭');
                }
              })
              HdsRow({
                title: '提示方式', value: this.promptLabel(), subtitle: '同一条提示 2 秒内不重复',
                onTap: () => { this.togglePromptMode().catch(() => {}); }
              })
              HdsRow({
                title: '构图辅助线', value: this.gridLabel(), onTap: () => { this.cycleGrid().catch(() => {}); }
              })
              ToggleRow({
                title: '自动保存到系统图库', subtitle: '使用系统安全控件按次保存，不申请全盘相册权限',
                checked: this.store.settings.autoSaveToGallery, showDivider: false,
                onChange: (v: boolean) => {
                  this.store.updateSettings({ autoSaveToGallery: v }).catch(() => {});
                }
              })
            }
            .backgroundColor($r('app.color.bg_card')).borderRadius(16).margin({ left: 16, right: 16 })

            SectionLabel({ text: '隐私与数据安全' })
            Column() {
              HdsRow({
                title: '系统权限管理', value: '最小授权', showIcon: true, icon: $r('app.media.ic_lock'),
                onTap: () => { this.openPermissions().catch(() => {}); }
              })
              HdsRow({
                title: '隐私合规弹窗预览', showIcon: true, icon: $r('app.media.ic_info'),
                onTap: () => {
                  this.showSettings = false;
                  setTimeout(() => { this.showPrivacy = true; }, 300);
                }
              })
              HdsRow({
                title: '导出本地备份', showIcon: true, icon: $r('app.media.ic_project'),
                onTap: () => { this.exportBackup().catch(() => {}); }
              })
              HdsRow({
                title: '抹除全部本地数据', danger: true, showIcon: true, icon: $r('app.media.ic_trash'),
                onTap: () => this.confirmWipe()
              })
            }
            .backgroundColor($r('app.color.bg_card')).borderRadius(16).margin({ left: 16, right: 16 })

            SectionLabel({ text: '关于与法律信息' })
            Column() {
              HdsRow({ title: '用户协议', onTap: () => this.openDoc('terms') })
              HdsRow({ title: '隐私政策', onTap: () => this.openDoc('privacy') })
              HdsRow({ title: '个人信息收集清单', onTap: () => this.openDoc('collection') })
              HdsRow({ title: '第三方信息共享清单', onTap: () => this.openDoc('thirdparty') })
              HdsRow({
                title: '意见反馈', onTap: () => { this.settingsPage = 'feedback'; }
              })
              HdsRow({
                title: '关于 ProCam', value: `v${AppConstants.VERSION_NAME}`,
                onTap: () => {
                  this.showSettings = false;
                  setTimeout(() => { this.getUIContext().getRouter().pushUrl({ url: 'pages/AboutPage' }); }, 120);
                }
              })
            }
            .backgroundColor($r('app.color.bg_card')).borderRadius(16).margin({ left: 16, right: 16 })

            Text(`Version ${AppConstants.VERSION_NAME} (${AppConstants.VERSION_CODE}) · ${AppConstants.ICP}`)
              .fontSize(10.5)
              .fontColor($r('app.color.text_tertiary'))
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ top: 22, bottom: 30 })
          }
          .width('100%')
          .padding({ bottom: 8 })
        }
      .align(Alignment.Top)
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      } else if (this.settingsPage === 'permissions') {
        this.subPageHeader('系统权限管理')
        Scroll() {
          Column({ space: 4 }) {
            this.permissionRow('相机', '实时取景、构图分析与拍摄', this.permCamera, '仅在使用时调用')
            this.permissionRow('位置信息', '工程水印写入经纬度与地址', this.permLocation, '仅水印开启时调用')
            this.permissionRow('分布式数据协同', '双机无线监看与遥控快门', this.permDistributed, '仅双机监看时调用')
            this.permissionRow('图库写入', '用户主动保存成片到系统图库', true, '安全控件按次保存')
            Text('ProCam 不申请通讯录、麦克风、短信或后台定位权限。拒绝任何权限都不会影响单机拍摄与本地验真。')
              .fontSize(11.5)
              .lineHeight(18)
              .fontColor($r('app.color.text_secondary'))
              .padding(16)
          }
          .width('100%')
          .padding({ bottom: 24 })
        }
      .align(Alignment.Top)
        .layoutWeight(1)
      } else if (this.settingsPage === 'security') {
        this.subPageHeader('端侧安全架构')
        Scroll() {
          Column({ space: 10 }) {
            this.securityItem('Core Vision Kit', '骨骼点与主体识别', 'NPU 离线推理，视频帧不落盘、不上传')
            this.securityItem('HUKS 通用密钥库', 'ECDSA P-256 签名', '私钥常驻 TEE，导出公钥指纹用于验真')
            this.securityItem('Crypto Architecture', 'SHA-256 图像哈希', '对成片像素流与元数据分别计算摘要')
            this.securityItem('网络上传流量', '0 KB', '不含广告、统计或崩溃上报 SDK；仅可选的网络时间校准')
            Text('防篡改校验用于内部工程留痕与核验；如需司法采信，请结合权威可信时间戳或公证服务。')
              .fontSize(11.5)
              .lineHeight(18)
              .fontColor($r('app.color.text_secondary'))
              .padding(16)
          }
          .width('100%')
          .padding({ top: 6, bottom: 24 })
        }
      .align(Alignment.Top)
        .layoutWeight(1)
      } else if (this.settingsPage === 'feedback') {
        this.subPageHeader('意见反馈')
        Column({ space: 12 }) {
          Row({ space: 6 }) {
            ForEach(['功能建议', '画质问题', '水印校验'], (label: string, idx: number) => {
              Text(label)
                .fontSize(12)
                .fontWeight(this.feedbackCategory === idx ? FontWeight.Medium : FontWeight.Normal)
                .fontColor(this.feedbackCategory === idx ? $r('app.color.accent_amber_ink') : $r('app.color.text_secondary'))
                .height(32)
                .padding({ left: 14, right: 14 })
                .borderRadius(16)
                .backgroundColor(this.feedbackCategory === idx ? $r('app.color.accent_amber_bright') : $r('app.color.fill_subtle'))
                .onClick(() => { this.feedbackCategory = idx; })
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          TextArea({ placeholder: '请简述你遇到的问题或想要的能力…', text: this.feedbackText })
            .height(150)
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(14)
            .padding(14)
            .margin({ left: 16, right: 16 })
            .onChange((value: string) => { this.feedbackText = value; })

          Button('提交反馈')
            .width('92%')
            .height(46)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#111111')
            .backgroundColor($r('app.color.accent_amber_bright'))
            .borderRadius(12)
            .onClick(() => this.submitFeedback())
        }
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.sheet_bg'))
  }

  @Builder
  subPageHeader(title: string) {
    Row({ space: 10 }) {
      Stack() {
        Image($r('app.media.ic_chevron_left'))
          .width(17)
          .height(17)
          .fillColor($r('app.color.text_primary'))
      }
      .width(34)
      .height(34)
      .borderRadius(17)
      .backgroundColor($r('app.color.fill_subtle'))
      .onClick(() => { this.settingsPage = 'root'; })

      Text(title)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)

      Stack() {
        Image($r('app.media.ic_close'))
          .width(15)
          .height(15)
          .fillColor($r('app.color.text_secondary'))
      }
      .width(30)
      .height(30)
      .borderRadius(15)
      .backgroundColor($r('app.color.fill_subtle'))
      .onClick(() => { this.showSettings = false; })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 4, bottom: 10 })
  }

  @Builder
  permissionRow(title: string, detail: string, granted: boolean, scene: string) {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text(title).fontSize(14.5).fontColor($r('app.color.text_primary'))
        Text(detail).fontSize(10.5).fontColor($r('app.color.text_tertiary'))
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Column({ space: 2 }) {
        Text(granted ? '已授权' : '未授权')
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(granted ? $r('app.color.signal_green') : $r('app.color.text_tertiary'))
        Text(scene).fontSize(9.5).fontColor($r('app.color.text_tertiary'))
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .constraintSize({ minHeight: 58 })
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor($r('app.color.bg_card'))
    .borderRadius(12)
    .margin({ left: 16, right: 16 })
  }

  @Builder
  securityItem(title: string, subtitle: string, detail: string) {
    Column({ space: 4 }) {
      Row() {
        Text(title).fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary'))
        Blank()
        Text(subtitle).fontSize(10.5).fontColor($r('app.color.signal_green'))
      }
      .width('100%')
      Text(detail).fontSize(11.5).lineHeight(17).fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('app.color.bg_card'))
    .borderRadius(12)
    .margin({ left: 16, right: 16 })
  }

  @Builder
  poseSheet() {
    Column() {
      SheetHeader({
        title: '姿势模板', subtitle: `${PoseLibrary.all().length} 个姿势 · 描边对齐后轻振动`,
        onClose: () => { this.showPose = false; }
      })
      Scroll() {
        Row({ space: 6 }) {
          ForEach(PoseLibrary.categories(), (cat: string) => {
            Text(cat)
              .fontSize(12)
              .fontWeight(this.poseCategory === cat ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.poseCategory === cat ? $r('app.color.accent_amber_ink') : $r('app.color.text_secondary'))
              .height(30)
              .padding({ left: 13, right: 13 })
              .borderRadius(15)
              .backgroundColor(this.poseCategory === cat ? $r('app.color.accent_amber_bright') : $r('app.color.fill_subtle'))
              .onClick(() => { this.poseCategory = cat; })
          }, (cat: string) => cat)
        }
      }
      .align(Alignment.Top)
      .scrollable(ScrollDirection.Horizontal)
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 8 })
      .scrollBar(BarState.Off)

      Row() {
        Column({ space: 2 }) {
          Text(`当前 · ${this.activePose().name}`)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
          Text(this.activePose().hint)
            .fontSize(10.5)
            .fontColor($r('app.color.text_tertiary'))
            .maxLines(2)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        ToggleRow({
          title: '达标自动拍', checked: this.store.settings.poseAutoCapture, showDivider: false,
          onChange: (v: boolean) => {
            this.store.updateSettings({ poseAutoCapture: v }).catch(() => {});
          }
        })
        .width(160)
      }
      .width('100%')
      .padding({ left: 18, right: 10, top: 4, bottom: 4 })

      Grid() {
        ForEach(PoseLibrary.inCategory(this.poseCategory), (pose: PosePreset) => {
          GridItem() {
            Column({ space: 5 }) {
              Stack({ alignContent: Alignment.TopEnd }) {
                PoseMini({
                  pose: pose, widthVp: 62, heightVp: 84,
                  color: this.poseId === pose.id ? '#FFD60A' : 'rgba(255,255,255,0.55)'
                })
                if (pose.isProOnly && !this.isPro()) {
                  Row({ space: 2 }) {
                    Image($r('app.media.ic_lock')).width(9).height(9).fillColor('#111111')
                    Text('PRO').fontSize(7).fontWeight(FontWeight.Bold).fontColor('#111111')
                  }
                  .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                  .borderRadius(4)
                  .backgroundColor('#FFD60A')
                  .margin({ top: 4, right: 4 })
                }
              }
              Text(pose.name)
                .fontSize(11.5)
                .fontWeight(this.poseId === pose.id ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.poseId === pose.id ? $r('app.color.accent_amber') : $r('app.color.text_primary'))
                .maxLines(1)
              Text(pose.category)
                .fontSize(9)
                .fontColor($r('app.color.text_tertiary'))
            }
            .width('100%')
            .height('100%')
            .padding({ top: 8, bottom: 6 })
            .borderRadius(14)
            .backgroundColor($r('app.color.bg_card'))
            .border({
              width: this.poseId === pose.id ? 1.5 : 0.5,
              color: this.poseId === pose.id ? $r('app.color.accent_amber_bright') : $r('app.color.border_subtle')
            })
            .onClick(() => { this.pickPose(pose).catch(() => {}); })
          }
        }, (pose: PosePreset) => pose.id)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .columnsGap(8)
      .rowsGap(8)
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.sheet_bg'))
  }

  @Builder
  filterSheet() {
    Column() {
      SheetHeader({
        title: 'XMAGE 色卡', subtitle: `${ColorCardLibrary.all().length} 款影调 · 实时 GPU 颜色矩阵`,
        onClose: () => { this.showFilters = false; }
      })
      Scroll() {
        Row({ space: 6 }) {
          ForEach(ColorCardLibrary.categories(), (cat: string) => {
            Text(cat)
              .fontSize(12)
              .fontWeight(this.filterCategory === cat ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.filterCategory === cat ? $r('app.color.accent_amber_ink') : $r('app.color.text_secondary'))
              .height(30)
              .padding({ left: 13, right: 13 })
              .borderRadius(15)
              .backgroundColor(this.filterCategory === cat ? $r('app.color.accent_amber_bright') : $r('app.color.fill_subtle'))
              .onClick(() => { this.filterCategory = cat; })
          }, (cat: string) => cat)
        }
      }
      .align(Alignment.Top)
      .scrollable(ScrollDirection.Horizontal)
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 10 })
      .scrollBar(BarState.Off)

      Row({ space: 14 }) {
        Image($rawfile('demo/scene_gallery.jpg'))
          .width(96)
          .height(110)
          .objectFit(ImageFit.Cover)
          .borderRadius(10)
          .colorFilter(this.matrix())
        Column({ space: 6 }) {
          Text(this.activeTone().name)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
          Text(this.activeTone().description)
            .fontSize(11)
            .lineHeight(17)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
          Row() {
            Text('强度').fontSize(10.5).fontColor($r('app.color.text_tertiary'))
            Slider({ value: this.toneIntensity * 100, min: 0, max: 100, step: 1 })
              .layoutWeight(1)
              .selectedColor($r('app.color.accent_amber_bright'))
              .trackColor($r('app.color.fill_subtle'))
              .blockColor('#FFFFFF')
              .onChange((value: number) => { this.toneIntensity = value / 100; })
            Text(`${Math.round(this.toneIntensity * 100)}%`)
              .fontSize(10.5)
              .fontColor($r('app.color.text_secondary'))
              .width(34)
              .textAlign(TextAlign.End)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 8 })

      List({ space: 8 }) {
        ForEach(ColorCardLibrary.inCategory(this.filterCategory), (card: ColorCardPreset) => {
          ListItem() {
            Column({ space: 5 }) {
              Stack({ alignContent: Alignment.TopEnd }) {
                Column()
                  .width(60)
                  .height(60)
                  .borderRadius(12)
                  .backgroundColor(card.swatch)
                  .border({ width: 0.5, color: 'rgba(0,0,0,0.12)' })
                if (card.isProOnly && !this.isPro()) {
                  Row({ space: 2 }) {
                    Image($r('app.media.ic_lock')).width(8).height(8).fillColor('#111111')
                    Text('PRO').fontSize(6.5).fontWeight(FontWeight.Bold).fontColor('#111111')
                  }
                  .padding({ left: 3, right: 3, top: 1, bottom: 1 })
                  .borderRadius(3)
                  .backgroundColor('#FFD60A')
                }
              }
              Text(card.name)
                .fontSize(9.5)
                .fontColor(this.toneId === card.id ? $r('app.color.accent_amber') : $r('app.color.text_primary'))
                .maxLines(1)
            }
            .width(78)
            .height(100)
            .padding({ top: 8, bottom: 6 })
            .borderRadius(12)
            .backgroundColor($r('app.color.bg_card'))
            .border({
              width: this.toneId === card.id ? 1.5 : 0.5,
              color: this.toneId === card.id ? $r('app.color.accent_amber_bright') : $r('app.color.border_subtle')
            })
            .onClick(() => {
              if (card.isProOnly && !this.isPro()) {
                this.showToast('该色卡属于 Pro 色卡包');
              } else {
                this.setTone(card.id).catch(() => {});
              }
            })
          }
        }, (card: ColorCardPreset) => card.id)
      }
      .listDirection(Axis.Horizontal)
      .height(116)
      .padding({ left: 16, right: 16 })
      .scrollBar(BarState.Off)

      Button('完成')
        .width('92%')
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.accent_amber_ink'))
        .backgroundColor($r('app.color.accent_amber_bright'))
        .borderRadius(12)
        .margin({ top: 8, bottom: 20 })
        .onClick(() => { this.showFilters = false; })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.sheet_bg'))
  }

  @Builder
  watermarkSheet() {
    Column() {
      SheetHeader({
        title: '工程水印与验真', subtitle: 'HUKS 硬件签名 · 离线可校验',
        onClose: () => { this.showWatermarkSheet = false; }
      })
      Scroll() {
        Column({ space: 10 }) {
          Row({ space: 10 }) {
            Column({ space: 3 }) {
              Text(this.activeProject().name)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
              Text(this.activeProject().partName)
                .fontSize(11)
                .fontColor($r('app.color.text_secondary'))
              Text(`${this.coordinateText()} · ${this.location.address}`)
                .fontSize(9.5)
                .fontColor($r('app.color.text_tertiary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Column({ space: 2 }) {
              Text('HUKS')
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.signal_green'))
                .fontFamily('monospace')
              Text(this.shortCode)
                .fontSize(9)
                .fontColor($r('app.color.text_tertiary'))
                .fontFamily('monospace')
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          .padding(14)
          .borderRadius(14)
          .backgroundColor($r('app.color.bg_card'))

          Row({ space: 8 }) {
            this.smallAction('切换项目', $r('app.media.ic_project'), () => {
              this.cycleProject().catch(() => {});
            })
            this.smallAction('编辑字段', $r('app.media.ic_edit'), () => this.openWatermarkEditor())
            this.smallAction('项目管理', $r('app.media.ic_grid'), () => this.openProjects())
          }
          .width('100%')

          SectionLabel({ text: '水印模板' })
          List({ space: 8 }) {
            ForEach(this.store.templates, (tpl: WatermarkTemplate) => {
              ListItem() {
                Column({ space: 3 }) {
                  Text(tpl.name)
                    .fontSize(11.5)
                    .fontWeight(this.store.settings.watermarkTemplateId === tpl.id ? FontWeight.Bold : FontWeight.Normal)
                    .fontColor(this.store.settings.watermarkTemplateId === tpl.id ? $r('app.color.accent_amber') : $r('app.color.text_primary'))
                  Text(tpl.position === 'TOP_LEFT' ? '左上' : tpl.position === 'TOP_RIGHT' ? '右上' : tpl.position === 'BOTTOM_RIGHT' ? '右下' : '左下')
                    .fontSize(8.5)
                    .fontColor($r('app.color.text_tertiary'))
                  if (tpl.isProOnly && !this.isPro()) {
                    Text('PRO').fontSize(7).fontWeight(FontWeight.Bold).fontColor($r('app.color.accent_amber'))
                  }
                }
                .width(86)
                .height(58)
                .justifyContent(FlexAlign.Center)
                .borderRadius(10)
                .backgroundColor($r('app.color.bg_card'))
                .border({
                  width: this.store.settings.watermarkTemplateId === tpl.id ? 1.5 : 0.5,
                  color: this.store.settings.watermarkTemplateId === tpl.id ? $r('app.color.accent_amber_bright') : $r('app.color.border_subtle')
                })
                .onClick(() => { this.setTemplate(tpl).catch(() => {}); })
              }
            }, (tpl: WatermarkTemplate) => tpl.id)
          }
          .listDirection(Axis.Horizontal)
          .height(64)
          .scrollBar(BarState.Off)

          Column() {
            ToggleRow({
              title: '防伪水印', subtitle: '关闭后成片不写入水印与签名',
              checked: this.store.settings.watermarkEnabled,
              onChange: (v: boolean) => {
                this.store.updateSettings({ watermarkEnabled: v }).catch(() => {});
              }
            })
            ToggleRow({
              title: 'HUKS 硬件签名', subtitle: 'SHA-256 图像哈希 + ECDSA P-256 签名',
              checked: this.activeTemplate().enableTamperProof,
              onChange: (v: boolean) => {
                this.updateTemplateProof(v);
              }
            })
            ToggleRow({
              title: '记录位置', subtitle: this.location.source === 'GPS' ? 'GPS 已就绪' : '未授权时使用项目手填地址',
              checked: this.store.settings.locationEnabled,
              onChange: (v: boolean) => {
                if (v) {
                  this.ensureLocation().catch(() => {});
                } else {
                  this.store.updateSettings({ locationEnabled: false }).catch(() => {});
                }
              }
            })
            ToggleRow({
              title: '网络时间校准', subtitle: this.timeSource === 'NETWORK' ? '已用网络时间' : '当前为系统时间',
              checked: this.store.settings.networkTimeEnabled,
              onChange: (v: boolean) => {
                this.store.updateSettings({ networkTimeEnabled: v }).catch(() => {});
                this.refreshTimeAndLocation().catch(() => {});
              }
            })
            ToggleRow({
              title: '同时保存到系统图库', checked: this.store.settings.autoSaveToGallery,
              showDivider: false,
              onChange: (v: boolean) => {
                this.store.updateSettings({ autoSaveToGallery: v }).catch(() => {});
              }
            })
          }
          .width('100%')
          .borderRadius(16)
          .backgroundColor($r('app.color.bg_card'))
          .clip(true)

          Row({ space: 8 }) {
            Button('校验最新原图')
              .layoutWeight(1)
              .height(42)
              .fontSize(12.5)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.accent_amber_ink'))
              .backgroundColor($r('app.color.accent_amber_bright'))
              .borderRadius(10)
              .onClick(() => this.openVerify())
            Button('从相册导入校验')
              .layoutWeight(1)
              .height(42)
              .fontSize(12.5)
              .fontColor($r('app.color.text_primary'))
              .backgroundColor($r('app.color.fill_subtle'))
              .borderRadius(10)
              .onClick(() => {
                this.showWatermarkSheet = false;
                setTimeout(() => {
                  this.getUIContext().getRouter().pushUrl({ url: 'pages/VerifyPage', params: { mode: 'import' } });
                }, 120);
              })
          }
          .width('100%')

          Text('防篡改校验用于内部工程留痕与核验；如需司法采信，请结合权威可信时间戳或公证服务。')
            .fontSize(10)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 4, right: 4 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 30 })
      }
      .align(Alignment.Top)
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.sheet_bg'))
  }

  private updateTemplateProof(enabled: boolean): void {
    const tpl = this.activeTemplate();
    const next: WatermarkTemplate = {
      id: tpl.id, name: tpl.name, style: tpl.style, position: tpl.position, opacity: tpl.opacity,
      showWeather: tpl.showWeather, showAltitude: tpl.showAltitude, showPhotographer: tpl.showPhotographer,
      showNote: tpl.showNote, enableTamperProof: enabled, isProOnly: tpl.isProOnly
    };
    this.store.updateTemplate(next).then(() => {
      this.showToast(enabled ? '防伪签名已开启' : '防伪签名已关闭');
    });
  }

  private async cycleProject(): Promise<void> {
    const list = this.store.projects;
    if (list.length === 0) {
      this.openProjects();
      return;
    }
    let idx = 0;
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === this.store.settings.currentProjectId) idx = i;
    }
    await this.setProject(list[(idx + 1) % list.length]);
  }

  @Builder
  smallAction(label: string, icon: Resource, onTap: () => void) {
    Row({ space: 5 }) {
      Image(icon).width(14).height(14).fillColor($r('app.color.text_secondary'))
      Text(label).fontSize(11).fontColor($r('app.color.text_secondary'))
    }
    .height(32)
    .padding({ left: 10, right: 10 })
    .borderRadius(9)
    .backgroundColor($r('app.color.fill_subtle'))
    .onClick(() => onTap())
  }

  private isoLabel(): string {
    const values: string[] = ['AUTO', '100', '200', '400', '800', '1600'];
    return values[Math.min(values.length - 1, Math.max(0, this.proIso))];
  }

  private shutterLabel(): string {
    const values: string[] = ['AUTO', '1/60', '1/125', '1/250', '1/500', '1/1000'];
    return values[Math.min(values.length - 1, Math.max(0, this.proShutter))];
  }

  private wbLabel(): string {
    const values: string[] = ['AUTO', '2800K', '4000K', '5200K', '6500K'];
    return values[Math.min(values.length - 1, Math.max(0, this.proWb))];
  }

  private evLabel(): string {
    return this.proEv > 0 ? `+${this.proEv.toFixed(1)} EV` : `${this.proEv.toFixed(1)} EV`;
  }

  private histogramValues(): number[] {
    return [12, 18, 26, 34, 48, 62, 74, 86, 96, 88, 76, 66, 58, 52, 46, 42, 38, 34, 30, 28, 24, 20, 16, 12, 9, 7, 5, 3];
  }

  @Builder
  proSliderBlock(label: string, valueText: string, value: number, min: number, max: number, step: number, onChange: (v: number) => void) {
    Column({ space: 4 }) {
      Row() {
        Text(label).fontSize(12).fontColor($r('app.color.text_primary'))
        Blank()
        Text(valueText).fontSize(11).fontColor($r('app.color.accent_amber')).fontFamily('monospace')
      }
      .width('100%')
      Slider({ value: value, min: min, max: max, step: step })
        .width('100%')
        .selectedColor($r('app.color.accent_amber_bright'))
        .trackColor($r('app.color.fill_subtle'))
        .blockColor('#FFFFFF')
        .onChange((v: number) => onChange(v))
    }
    .width('100%')
  }

  @Builder
  proChip(label: string, active: boolean, onTap: () => void) {
    Text(label)
      .fontSize(10.5)
      .fontWeight(active ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(active ? $r('app.color.accent_amber_ink') : $r('app.color.text_secondary'))
      .height(28)
      .padding({ left: 10, right: 10 })
      .borderRadius(14)
      .backgroundColor(active ? $r('app.color.accent_amber_bright') : $r('app.color.fill_subtle'))
      .onClick(() => onTap())
  }

  @Builder
  proSheet() {
    Column() {
      SheetHeader({
        title: '专业模式', subtitle: '按设备能力动态查询 · 端侧实时直方图',
        onClose: () => { this.showProPanel = false; }
      })
      Scroll() {
        Column({ space: 12 }) {
          Column({ space: 6 }) {
            Row() {
              Text('实时直方图').fontSize(11).fontColor($r('app.color.text_secondary'))
              Blank()
              Text('RGB · 15Hz').fontSize(9).fontColor($r('app.color.text_tertiary')).fontFamily('monospace')
            }
            .width('100%')
            Row({ space: 2 }) {
              ForEach(this.histogramValues(), (v: number, idx: number) => {
                Row()
                  .width(4)
                  .height(Math.max(3, v))
                  .borderRadius({ topLeft: 1, topRight: 1 })
                  .backgroundColor(idx < 10 ? '#FFFFFF' : idx < 20 ? '#FFD60A' : '#8CFFFFFF')
                  .opacity(0.82)
              }, (v: number, idx: number) => `${idx}`)
            }
            .width('100%')
            .height(104)
            .alignItems(VerticalAlign.Bottom)
            .padding({ left: 2, right: 2, bottom: 2 })
            .borderRadius(8)
            .backgroundColor($r('app.color.bg_card'))
          }
          .width('100%')
          .padding(12)
          .borderRadius(12)
          .backgroundColor($r('app.color.bg_card'))

          this.proSliderBlock('曝光补偿', this.evLabel(), this.proEv, -2, 2, 0.1, (v: number) => { this.proEv = v; })
          this.proSliderBlock('手动对焦', `${Math.round(this.proFocus)}%`, this.proFocus, 0, 100, 1, (v: number) => { this.proFocus = v; })

          Column({ space: 6 }) {
            Text('ISO').fontSize(11).fontColor($r('app.color.text_secondary')).width('100%')
            Scroll() {
              Row({ space: 6 }) {
                ForEach(['AUTO', '100', '200', '400', '800', '1600'], (label: string, idx: number) => {
                  this.proChip(label, this.proIso === idx, () => { this.proIso = idx; })
                }, (label: string) => label)
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .width('100%')
            .scrollBar(BarState.Off)
          }
          .width('100%')

          Column({ space: 6 }) {
            Text('快门').fontSize(11).fontColor($r('app.color.text_secondary')).width('100%')
            Scroll() {
              Row({ space: 6 }) {
                ForEach(['AUTO', '1/60', '1/125', '1/250', '1/500', '1/1000'], (label: string, idx: number) => {
                  this.proChip(label, this.proShutter === idx, () => { this.proShutter = idx; })
                }, (label: string) => label)
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .width('100%')
            .scrollBar(BarState.Off)
          }
          .width('100%')

          Column({ space: 6 }) {
            Text('白平衡').fontSize(11).fontColor($r('app.color.text_secondary')).width('100%')
            Scroll() {
              Row({ space: 6 }) {
                ForEach(['AUTO', '2800K', '4000K', '5200K', '6500K'], (label: string, idx: number) => {
                  this.proChip(label, this.proWb === idx, () => { this.proWb = idx; })
                }, (label: string) => label)
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .width('100%')
            .scrollBar(BarState.Off)
          }
          .width('100%')

          Row({ space: 8 }) {
            Text('当前读数').fontSize(10.5).fontColor($r('app.color.text_tertiary'))
            Text(`${this.activeZoom().focal} · f/1.6 · ${this.shutterLabel()} · ISO ${this.isoLabel()} · ${this.wbLabel()}`)
              .fontSize(10)
              .fontColor($r('app.color.text_secondary'))
              .fontFamily('monospace')
              .layoutWeight(1)
              .textAlign(TextAlign.End)
          }
          .width('100%')
          .padding(10)
          .borderRadius(8)
          .backgroundColor($r('app.color.bg_card'))

          Text('演示构建中，参数面板与直方图为可交互演示；正式 CameraKit 接入后会按设备支持动态展示 ISO / 快门 / 白平衡能力，不可用项置灰说明。')
            .fontSize(10)
            .lineHeight(15)
            .fontColor($r('app.color.text_tertiary'))
            .padding({ left: 2, right: 2, bottom: 22 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 2 })
      }
      .align(Alignment.Top)
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.sheet_bg'))
  }

  @Builder
  collabSheet() {
    Column() {
      SheetHeader({
        title: '双机协同', subtitle: '同账号可信设备 · 点对点低延迟监看',
        onClose: () => { this.showCollab = false; }
      })
      Column({ space: 8 }) {
        ForEach(this.peers, (peer: PeerDevice) => {
          Row({ space: 10 }) {
            Stack() {
              Image($r('app.media.ic_monitor')).width(17).height(17).fillColor('#FFD60A')
            }
            .width(36)
            .height(36)
            .borderRadius(10)
            .backgroundColor('rgba(255,214,10,0.10)')
            Column({ space: 2 }) {
              Text(peer.name).fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary'))
              Text(peer.demo ? '本机演示设备' : '同账号可信设备')
                .fontSize(10)
                .fontColor($r('app.color.text_tertiary'))
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Text(peer.type === 'wearable' ? '遥控就绪' : '28ms')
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
              this.showToast('手表快门已就绪');
            } else {
              this.openMonitor(peer);
            }
          })
        }, (peer: PeerDevice) => peer.deviceId)

        Row({ space: 8 }) {
          Button(this.discovering ? '正在发现…' : '发现同账号设备')
            .layoutWeight(1)
            .height(42)
            .fontSize(12.5)
            .fontColor($r('app.color.accent_amber_ink'))
            .backgroundColor($r('app.color.accent_amber_bright'))
            .borderRadius(10)
            .enabled(!this.discovering)
            .onClick(() => {
              this.discoverDevices().catch(() => {});
            })
          Button('进入监看')
            .layoutWeight(1)
            .height(42)
            .fontSize(12.5)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor($r('app.color.fill_subtle'))
            .borderRadius(10)
            .onClick(() => {
              this.openMonitor(this.peers[0]);
            })
        }
        .width('100%')

        Text('双机监看需要两台设备登录同一华为账号、开启蓝牙与 Wi-Fi，并授权分布式数据协同。')
          .fontSize(10)
          .lineHeight(15)
          .fontColor($r('app.color.text_tertiary'))
          .padding({ left: 2, right: 2 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .backgroundColor($r('app.color.sheet_bg'))
  }
}
