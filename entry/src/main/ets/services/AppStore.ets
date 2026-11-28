import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo as fs } from '@kit.CoreFileKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../common/Constants';
import { Formatters } from '../common/Formatters';
import {
  AppSettings,
  CaptureMode,
  FormSnapshot,
  MembershipTier,
  PhotoRecord,
  ProjectRecord,
  SettingsPatch,
  TamperProofSignature,
  WatermarkTemplate,
  WatermarkPosition,
  WatermarkStyle
} from '../common/Types';
import { FormService } from './FormService';
import { HuksSigner } from './HuksSigner';
import { WatermarkService } from './WatermarkService';

const LOG_TAG: string = 'ProCamStore';
const KEY_SETTINGS: string = 'settings_v1';
const KEY_PHOTOS: string = 'photos_v1';
const KEY_PROJECTS: string = 'projects_v1';
const KEY_TEMPLATES: string = 'templates_v1';
const KEY_FORM: string = 'form_snapshot_v1';
const KEY_SEEDED: string = 'demo_seeded_v1';

interface DemoPhotoSpec {
  raw: string;
  file: string;
  projectId: string;
  projectName: string;
  part: string;
  toneId: string;
  toneName: string;
  code: string;
  ts: number;
  score: number;
  wm: boolean;
  mode: string;
}

interface BackupPayload {
  app: string;
  version: string;
  exportedAt: number;
  settings: AppSettings;
  projects: ProjectRecord[];
  templates: WatermarkTemplate[];
  photos: PhotoRecord[];
}

@ObservedV2
export class AppStore {
  private static instance: AppStore | null = null;

  static getInstance(): AppStore {
    if (AppStore.instance == null) {
      AppStore.instance = new AppStore();
    }
    return AppStore.instance;
  }

  private context: common.UIAbilityContext | null = null;
  private prefs: preferences.Preferences | null = null;

  @Trace initialized: boolean = false;
  @Trace settings: AppSettings = AppConstants.DEFAULT_SETTINGS;
  @Trace photos: PhotoRecord[] = [];
  @Trace projects: ProjectRecord[] = [];
  @Trace templates: WatermarkTemplate[] = [];
  @Trace lastToast: string = '';
  @Trace storageBytes: number = 0;

  async init(context: common.UIAbilityContext): Promise<void> {
    this.context = context;
    HuksSigner.init(context);
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: AppConstants.PREFS_NAME });
    } catch (e) {
      hilog.error(0x0001, LOG_TAG, 'prefs unavailable: %{public}s', JSON.stringify(e));
    }
    this.settings = this.loadSettings();
    this.projects = this.loadProjects();
    this.templates = this.loadTemplates();
    this.photos = this.loadPhotos();
    if (this.projects.length === 0) {
      this.projects = AppStore.buildSeedProjects();
      await this.persistProjects();
    }
    if (this.templates.length === 0) {
      this.templates = AppStore.buildTemplates();
      await this.persistTemplates();
    }
    if (this.photos.length === 0) {
      const seeded = this.getString(KEY_SEEDED, '') === '1';
      if (!seeded) {
        await this.seedDemoPhotos();
      }
    }
    this.storageBytes = this.computeStorageBytes();
    await this.refreshFormSnapshot();
    this.initialized = true;
  }

  private getString(key: string, fallback: string): string {
    if (this.prefs == null) return fallback;
    try {
      return this.prefs.getSync(key, fallback) as string;
    } catch (_e) {
      return fallback;
    }
  }

  private putString(key: string, value: string): void {
    if (this.prefs == null) return;
    try {
      this.prefs.putSync(key, value);
      this.prefs.flush().catch(() => {});
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'persist %{public}s failed: %{public}s', key, JSON.stringify(e));
    }
  }

  private loadSettings(): AppSettings {
    const raw = this.getString(KEY_SETTINGS, '');
    if (raw.length === 0) return AppConstants.DEFAULT_SETTINGS;
    try {
      const parsed = JSON.parse(raw) as AppSettings;
      return AppStore.normalizeSettings(parsed);
    } catch (_e) {
      return AppConstants.DEFAULT_SETTINGS;
    }
  }

  private static normalizeSettings(raw: AppSettings): AppSettings {
    const d = AppConstants.DEFAULT_SETTINGS;
    return {
      themeMode: raw.themeMode !== undefined ? raw.themeMode : d.themeMode,
      privacyAccepted: raw.privacyAccepted !== undefined ? raw.privacyAccepted : d.privacyAccepted,
      onboardingDone: raw.onboardingDone !== undefined ? raw.onboardingDone : d.onboardingDone,
      gridMode: raw.gridMode !== undefined ? raw.gridMode : d.gridMode,
      promptMode: raw.promptMode !== undefined ? raw.promptMode : d.promptMode,
      autoShutter: raw.autoShutter !== undefined ? raw.autoShutter : d.autoShutter,
      liveCapsuleEnabled: raw.liveCapsuleEnabled !== undefined ? raw.liveCapsuleEnabled : d.liveCapsuleEnabled,
      autoSaveToGallery: raw.autoSaveToGallery !== undefined ? raw.autoSaveToGallery : d.autoSaveToGallery,
      watermarkEnabled: raw.watermarkEnabled !== undefined ? raw.watermarkEnabled : d.watermarkEnabled,
      watermarkTemplateId: raw.watermarkTemplateId !== undefined ? raw.watermarkTemplateId : d.watermarkTemplateId,
      currentProjectId: raw.currentProjectId !== undefined ? raw.currentProjectId : d.currentProjectId,
      toneId: raw.toneId !== undefined ? raw.toneId : d.toneId,
      poseId: raw.poseId !== undefined ? raw.poseId : d.poseId,
      zoomLabel: raw.zoomLabel !== undefined ? raw.zoomLabel : d.zoomLabel,
      captureMode: raw.captureMode !== undefined ? raw.captureMode : d.captureMode,
      showHistogram: raw.showHistogram !== undefined ? raw.showHistogram : d.showHistogram,
      largeTextMode: raw.largeTextMode !== undefined ? raw.largeTextMode : d.largeTextMode,
      hapticEnabled: raw.hapticEnabled !== undefined ? raw.hapticEnabled : d.hapticEnabled,
      locationEnabled: raw.locationEnabled !== undefined ? raw.locationEnabled : d.locationEnabled,
      networkTimeEnabled: raw.networkTimeEnabled !== undefined ? raw.networkTimeEnabled : d.networkTimeEnabled,
      poseAutoCapture: raw.poseAutoCapture !== undefined ? raw.poseAutoCapture : d.poseAutoCapture,
      membership: raw.membership !== undefined ? raw.membership : d.membership,
      memberSince: raw.memberSince !== undefined ? raw.memberSince : d.memberSince,
      feedbackCount: raw.feedbackCount !== undefined ? raw.feedbackCount : d.feedbackCount
    };
  }

  private loadProjects(): ProjectRecord[] {
    const raw = this.getString(KEY_PROJECTS, '');
    if (raw.length === 0) return [];
    try {
      return JSON.parse(raw) as ProjectRecord[];
    } catch (_e) {
      return [];
    }
  }

  private loadTemplates(): WatermarkTemplate[] {
    const raw = this.getString(KEY_TEMPLATES, '');
    if (raw.length === 0) return [];
    try {
      return JSON.parse(raw) as WatermarkTemplate[];
    } catch (_e) {
      return [];
    }
  }

  private loadPhotos(): PhotoRecord[] {
    const raw = this.getString(KEY_PHOTOS, '');
    if (raw.length === 0) return [];
    try {
      const list = JSON.parse(raw) as PhotoRecord[];
      list.sort((a: PhotoRecord, b: PhotoRecord) => b.createdAt - a.createdAt);
      return list;
    } catch (_e) {
      return [];
    }
  }

  private static buildSeedProjects(): ProjectRecord[] {
    const out: ProjectRecord[] = [];
    const now = Date.now();
    for (let i = 0; i < AppConstants.PROJECT_SEEDS.length; i++) {
      const seed = AppConstants.PROJECT_SEEDS[i];
      const id = i === 0 ? 'proj_jinjiang' : i === 1 ? 'proj_tianfu' : 'proj_metro';
      out.push({
        id: id,
        name: seed.name,
        partName: seed.partName,
        address: seed.address,
        latitude: seed.latitude,
        longitude: seed.longitude,
        note: i === 0 ? '今日重点检查 12F 梁板钢筋绑扎与保护层厚度' : '',
        photographer: '王工',
        weather: i === 0 ? '多云 18℃' : i === 1 ? '晴 21℃' : '阴 17℃',
        altitude: 498 + i * 12,
        active: true,
        createdAt: now - (i + 1) * 86400000
      });
    }
    return out;
  }

  private static buildTemplates(): WatermarkTemplate[] {
    const out: WatermarkTemplate[] = [];
    for (let i = 0; i < AppConstants.WATERMARK_TEMPLATES.length; i++) {
      const t = AppConstants.WATERMARK_TEMPLATES[i];
      out.push({
        id: t.id,
        name: t.name,
        style: t.style as WatermarkStyle,
        position: t.position as WatermarkPosition,
        opacity: t.opacity,
        showWeather: t.showWeather,
        showAltitude: t.showAltitude,
        showPhotographer: t.showPhotographer,
        showNote: t.showNote,
        enableTamperProof: t.enableTamperProof,
        isProOnly: t.isProOnly
      });
    }
    return out;
  }

  private async persistSettings(): Promise<void> {
    this.putString(KEY_SETTINGS, JSON.stringify(this.settings));
  }

  private async persistPhotos(): Promise<void> {
    this.putString(KEY_PHOTOS, JSON.stringify(this.photos));
  }

  private async persistProjects(): Promise<void> {
    this.putString(KEY_PROJECTS, JSON.stringify(this.projects));
  }

  private async persistTemplates(): Promise<void> {
    this.putString(KEY_TEMPLATES, JSON.stringify(this.templates));
  }

  copySettings(): AppSettings {
    const s = this.settings;
    return {
      themeMode: s.themeMode,
      privacyAccepted: s.privacyAccepted,
      onboardingDone: s.onboardingDone,
      gridMode: s.gridMode,
      promptMode: s.promptMode,
      autoShutter: s.autoShutter,
      liveCapsuleEnabled: s.liveCapsuleEnabled,
      autoSaveToGallery: s.autoSaveToGallery,
      watermarkEnabled: s.watermarkEnabled,
      watermarkTemplateId: s.watermarkTemplateId,
      currentProjectId: s.currentProjectId,
      toneId: s.toneId,
      poseId: s.poseId,
      zoomLabel: s.zoomLabel,
      captureMode: s.captureMode,
      showHistogram: s.showHistogram,
      largeTextMode: s.largeTextMode,
      hapticEnabled: s.hapticEnabled,
      locationEnabled: s.locationEnabled,
      networkTimeEnabled: s.networkTimeEnabled,
      poseAutoCapture: s.poseAutoCapture,
      membership: s.membership,
      memberSince: s.memberSince,
      feedbackCount: s.feedbackCount
    };
  }

  async updateSettings(patch: SettingsPatch): Promise<void> {
    const next = this.copySettings();
    if (patch.themeMode !== undefined) next.themeMode = patch.themeMode;
    if (patch.privacyAccepted !== undefined) next.privacyAccepted = patch.privacyAccepted;
    if (patch.onboardingDone !== undefined) next.onboardingDone = patch.onboardingDone;
    if (patch.gridMode !== undefined) next.gridMode = patch.gridMode;
    if (patch.promptMode !== undefined) next.promptMode = patch.promptMode;
    if (patch.autoShutter !== undefined) next.autoShutter = patch.autoShutter;
    if (patch.liveCapsuleEnabled !== undefined) next.liveCapsuleEnabled = patch.liveCapsuleEnabled;
    if (patch.autoSaveToGallery !== undefined) next.autoSaveToGallery = patch.autoSaveToGallery;
    if (patch.watermarkEnabled !== undefined) next.watermarkEnabled = patch.watermarkEnabled;
    if (patch.watermarkTemplateId !== undefined) next.watermarkTemplateId = patch.watermarkTemplateId;
    if (patch.currentProjectId !== undefined) next.currentProjectId = patch.currentProjectId;
    if (patch.toneId !== undefined) next.toneId = patch.toneId;
    if (patch.poseId !== undefined) next.poseId = patch.poseId;
    if (patch.zoomLabel !== undefined) next.zoomLabel = patch.zoomLabel;
    if (patch.captureMode !== undefined) next.captureMode = patch.captureMode;
    if (patch.showHistogram !== undefined) next.showHistogram = patch.showHistogram;
    if (patch.largeTextMode !== undefined) next.largeTextMode = patch.largeTextMode;
    if (patch.hapticEnabled !== undefined) next.hapticEnabled = patch.hapticEnabled;
    if (patch.locationEnabled !== undefined) next.locationEnabled = patch.locationEnabled;
    if (patch.networkTimeEnabled !== undefined) next.networkTimeEnabled = patch.networkTimeEnabled;
    if (patch.poseAutoCapture !== undefined) next.poseAutoCapture = patch.poseAutoCapture;
    if (patch.membership !== undefined) next.membership = patch.membership;
    if (patch.memberSince !== undefined) next.memberSince = patch.memberSince;
    if (patch.feedbackCount !== undefined) next.feedbackCount = patch.feedbackCount;
    this.settings = next;
    await this.persistSettings();
  }

  async acceptPrivacy(): Promise<void> {
    await this.updateSettings({ privacyAccepted: true });
  }

  async completeOnboarding(): Promise<void> {
    await this.updateSettings({ onboardingDone: true, privacyAccepted: true });
  }

  isPro(): boolean {
    return this.settings.membership === 'pro' || this.settings.membership === 'team';
  }

  async unlockMembership(tier: MembershipTier): Promise<void> {
    await this.updateSettings({ membership: tier, memberSince: Date.now() });
  }

  async restoreMembership(): Promise<boolean> {
    if (this.settings.membership !== 'free') return true;
    return false;
  }

  currentProject(): ProjectRecord {
    for (let i = 0; i < this.projects.length; i++) {
      if (this.projects[i].id === this.settings.currentProjectId) return this.projects[i];
    }
    return this.projects.length > 0 ? this.projects[0] : {
      id: 'proj_default',
      name: '未命名项目',
      partName: '现场记录',
      address: '手动地址',
      latitude: 30.5731,
      longitude: 104.0612,
      note: '',
      photographer: '王工',
      weather: '多云 18℃',
      altitude: 498,
      active: true,
      createdAt: Date.now()
    };
  }

  projectById(id: string): ProjectRecord | null {
    for (let i = 0; i < this.projects.length; i++) {
      if (this.projects[i].id === id) return this.projects[i];
    }
    return null;
  }

  currentTemplate(): WatermarkTemplate {
    for (let i = 0; i < this.templates.length; i++) {
      if (this.templates[i].id === this.settings.watermarkTemplateId) return this.templates[i];
    }
    return this.templates.length > 0 ? this.templates[0] : AppStore.buildTemplates()[0];
  }

  templateById(id: string): WatermarkTemplate | null {
    for (let i = 0; i < this.templates.length; i++) {
      if (this.templates[i].id === id) return this.templates[i];
    }
    return null;
  }

  async createProject(name: string, partName: string, address: string, lat: number, lng: number): Promise<ProjectRecord> {
    const project: ProjectRecord = {
      id: `proj_${Date.now()}`,
      name: name.trim().length > 0 ? name.trim() : '未命名项目',
      partName: partName.trim(),
      address: address.trim(),
      latitude: lat,
      longitude: lng,
      note: '',
      photographer: '王工',
      weather: '多云 18℃',
      altitude: 498,
      active: true,
      createdAt: Date.now()
    };
    this.projects = [project, ...this.projects];
    await this.persistProjects();
    await this.updateSettings({ currentProjectId: project.id });
    return project;
  }

  async updateProject(project: ProjectRecord): Promise<void> {
    const next: ProjectRecord[] = [];
    for (let i = 0; i < this.projects.length; i++) {
      next.push(this.projects[i].id === project.id ? project : this.projects[i]);
    }
    this.projects = next;
    await this.persistProjects();
  }

  async updateTemplate(template: WatermarkTemplate): Promise<void> {
    const next: WatermarkTemplate[] = [];
    for (let i = 0; i < this.templates.length; i++) {
      next.push(this.templates[i].id === template.id ? template : this.templates[i]);
    }
    this.templates = next;
    await this.persistTemplates();
  }

  async deleteProject(id: string): Promise<void> {
    this.projects = this.projects.filter((p: ProjectRecord) => p.id !== id);
    await this.persistProjects();
    if (this.settings.currentProjectId === id && this.projects.length > 0) {
      await this.updateSettings({ currentProjectId: this.projects[0].id });
    }
  }

  async addPhoto(photo: PhotoRecord): Promise<void> {
    this.photos = [photo, ...this.photos];
    this.storageBytes = this.computeStorageBytes();
    await this.persistPhotos();
    await this.refreshFormSnapshot();
  }

  async deletePhoto(id: string): Promise<void> {
    const target = this.photoById(id);
    if (target != null) {
      try {
        fs.unlinkSync(target.filePath);
      } catch (_e) {
        // file may be gone
      }
    }
    this.photos = this.photos.filter((p: PhotoRecord) => p.id !== id);
    this.storageBytes = this.computeStorageBytes();
    await this.persistPhotos();
    await this.refreshFormSnapshot();
  }

  photoById(id: string): PhotoRecord | null {
    for (let i = 0; i < this.photos.length; i++) {
      if (this.photos[i].id === id) return this.photos[i];
    }
    return null;
  }

  async toggleFavorite(id: string): Promise<void> {
    const next: PhotoRecord[] = [];
    for (let i = 0; i < this.photos.length; i++) {
      const p = this.photos[i];
      if (p.id === id) {
        next.push({
          id: p.id,
          filePath: p.filePath,
          createdAt: p.createdAt,
          mode: p.mode,
          toneId: p.toneId,
          toneName: p.toneName,
          projectId: p.projectId,
          projectName: p.projectName,
          partName: p.partName,
          width: p.width,
          height: p.height,
          compositionScore: p.compositionScore,
          poseId: p.poseId,
          watermarkTemplateId: p.watermarkTemplateId,
          watermarkVisible: p.watermarkVisible,
          favorite: !p.favorite,
          isDemo: p.isDemo,
          tamperProof: p.tamperProof
        });
      } else {
        next.push(p);
      }
    }
    this.photos = next;
    await this.persistPhotos();
  }

  todayPhotos(projectId: string = ''): PhotoRecord[] {
    const now = new Date();
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    return this.photos.filter((p: PhotoRecord) => {
      if (p.createdAt < start) return false;
      if (projectId.length > 0 && p.projectId !== projectId) return false;
      return true;
    });
  }

  todayCount(projectId: string = ''): number {
    return this.todayPhotos(projectId).length;
  }

  watermarkCount(): number {
    let n = 0;
    for (let i = 0; i < this.photos.length; i++) {
      if (this.photos[i].tamperProof != null) n++;
    }
    return n;
  }

  totalBytes(): number {
    return this.storageBytes;
  }

  private computeStorageBytes(): number {
    let bytes = 0;
    for (let i = 0; i < this.photos.length; i++) {
      try {
        bytes += fs.statSync(this.photos[i].filePath).size;
      } catch (_e) {
        // ignore missing file
      }
    }
    return bytes;
  }

  async refreshFormSnapshot(): Promise<void> {
    const project = this.currentProject();
    const latest = this.photos.length > 0 ? this.photos[0] : null;
    const snapshot: FormSnapshot = {
      projectName: project.name,
      todayCount: this.todayCount(project.id),
      shortCode: latest != null && latest.tamperProof != null ? latest.tamperProof.shortCode : 'PC-——-——',
      lastCaptureAt: latest != null ? latest.createdAt : 0,
      signed: latest != null && latest.tamperProof != null,
      updatedAt: Date.now()
    };
    this.putString(KEY_FORM, JSON.stringify(snapshot));
    if (this.context != null) {
      FormService.push(this.context, snapshot).catch(() => {});
    }
  }

  async seedDemoPhotos(): Promise<void> {
    if (this.context == null) return;
    const dir = `${this.context.filesDir}/photos`;
    try {
      fs.mkdirSync(dir);
    } catch (_e) {
      // exists
    }
    const now = Date.now();
    const specs: DemoPhotoSpec[] = [
      { raw: 'demo/gallery_01.jpg', file: 'demo_01.jpg', projectId: 'proj_jinjiang', projectName: '锦江三期B2', part: '主体结构 · 12F 梁板', toneId: 'warm_sun', toneName: '暖阳', code: 'PC-8F3A-91C2', ts: now - 12 * 60000, score: 92, wm: true, mode: 'watermark' },
      { raw: 'demo/gallery_02.jpg', file: 'demo_02.jpg', projectId: 'proj_tianfu', projectName: '天府大道管廊', part: 'K3+250 综合舱', toneId: 'vivid', toneName: '鲜艳', code: 'PC-7C19-4E80', ts: now - 72 * 60000, score: 88, wm: true, mode: 'color' },
      { raw: 'demo/gallery_03.jpg', file: 'demo_03.jpg', projectId: '', projectName: '人像构图', part: '三分构图练习', toneId: 'mono', toneName: '黑白', code: '', ts: now - 5 * 3600000, score: 86, wm: false, mode: 'pose' }
    ];
    const seeded: PhotoRecord[] = [];
    for (let i = 0; i < specs.length; i++) {
      const s = specs[i];
      const path = `${dir}/${s.file}`;
      try {
        const raw = this.context.resourceManager.getRawFileContentSync(s.raw);
        const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
        fs.writeSync(file.fd, raw.buffer.slice(raw.byteOffset, raw.byteOffset + raw.byteLength));
        fs.closeSync(file.fd);
      } catch (e) {
        hilog.warn(0x0001, LOG_TAG, 'seed copy failed: %{public}s', JSON.stringify(e));
        continue;
      }
      let proof: TamperProofSignature | null = null;
      if (s.wm) {
        try {
          proof = await WatermarkService.createProof(path, {
          capturedAtUtc: s.ts,
          timeSource: 'LOCAL',
          locationSource: 'MANUAL',
          latitude: s.projectId === 'proj_tianfu' ? 30.5016 : 30.5731,
          longitude: s.projectId === 'proj_tianfu' ? 104.0745 : 104.0612,
          address: s.projectId === 'proj_tianfu' ? '成都市天府大道南段 · 综合管廊 K3 标段' : '成都市锦江区三圣乡 · 锦江三期 B2 地块',
          projectName: s.projectName,
          partName: s.part,
          toneId: s.toneId,
          compositionScore: s.score,
          deviceModel: deviceInfo.marketName ? deviceInfo.marketName : deviceInfo.productModel
          }, s.code);
        } catch (e) {
          hilog.warn(0x0001, LOG_TAG, 'seed proof failed: %{public}s', JSON.stringify(e));
        }
      }
      seeded.push({
        id: `photo_demo_${i + 1}`,
        filePath: path,
        createdAt: s.ts,
        mode: s.mode as CaptureMode,
        toneId: s.toneId,
        toneName: s.toneName,
        projectId: s.projectId,
        projectName: s.projectName,
        partName: s.part,
        width: 1080,
        height: 1440,
        compositionScore: s.score,
        poseId: 'pose_stand_side',
        watermarkTemplateId: 'wm_classic_blue',
        watermarkVisible: s.wm,
        favorite: i === 0,
        isDemo: true,
        tamperProof: proof
      });
    }
    this.photos = seeded;
    this.putString(KEY_SEEDED, '1');
    await this.persistPhotos();
    this.storageBytes = this.computeStorageBytes();
  }

  async restoreDemoPhotos(): Promise<void> {
    this.photos = [];
    this.putString(KEY_SEEDED, '0');
    await this.persistPhotos();
    await this.seedDemoPhotos();
    await this.refreshFormSnapshot();
  }

  async wipeAll(): Promise<void> {
    for (let i = 0; i < this.photos.length; i++) {
      try {
        fs.unlinkSync(this.photos[i].filePath);
      } catch (_e) {
        // ignore
      }
    }
    this.photos = [];
    const wiped = this.copySettings();
    wiped.membership = 'free';
    wiped.memberSince = 0;
    wiped.feedbackCount = 0;
    this.settings = wiped;
    await this.persistPhotos();
    await this.persistSettings();
    await HuksSigner.deleteKey();
    this.putString(KEY_SEEDED, '1');
    this.storageBytes = 0;
    await this.refreshFormSnapshot();
  }

  async exportBackup(): Promise<string> {
    if (this.context == null) return '';
    const dir = `${this.context.filesDir}/backups`;
    try {
      fs.mkdirSync(dir);
    } catch (_e) {
      // exists
    }
    const payload: BackupPayload = {
      app: 'ProCam',
      version: AppConstants.VERSION_NAME,
      exportedAt: Date.now(),
      settings: this.settings,
      projects: this.projects,
      templates: this.templates,
      photos: this.photos
    };
    const path = `${dir}/procam_backup_${Formatters.monthDayKey(Date.now())}.json`;
    try {
      const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, JSON.stringify(payload, null, 2));
      fs.closeSync(file.fd);
      return path;
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'backup failed: %{public}s', JSON.stringify(e));
      return '';
    }
  }

  formSnapshot(): FormSnapshot {
    const raw = this.getString(KEY_FORM, '');
    if (raw.length > 0) {
      try {
        return JSON.parse(raw) as FormSnapshot;
      } catch (_e) {
        // fall through
      }
    }
    return {
      projectName: this.currentProject().name,
      todayCount: this.todayCount(this.currentProject().id),
      shortCode: 'PC-——-——',
      lastCaptureAt: 0,
      signed: false,
      updatedAt: Date.now()
    };
  }

  static emptyTemplate(): WatermarkTemplate {
    return {
      id: 'wm_classic_blue',
      name: '工程蓝底',
      style: 'CLASSIC_BLUE',
      position: 'BOTTOM_LEFT',
      opacity: 0.92,
      showWeather: true,
      showAltitude: true,
      showPhotographer: true,
      showNote: true,
      enableTamperProof: true,
      isProOnly: false
    };
  }
}
