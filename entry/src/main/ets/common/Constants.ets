import {
  AppSettings,
  WatermarkTemplate,
  GridOption,
  LegalDoc,
  ProjectSeed,
  ToneOption,
  ZoomOption
} from './Types';

export class AppConstants {
  static readonly PREFS_NAME: string = 'procam_prefs_v1';
  static readonly BUNDLE_NAME: string = 'tech.zhongbei.procam';
  static readonly VERSION_NAME: string = '1.0.0';
  static readonly VERSION_CODE: number = 1000000;
  static readonly ICP: string = '粤ICP备2026058800号-1A';
  static readonly HUKS_ALIAS: string = 'procam_watermark_ecdsa_p256_v1';
  static readonly PAGE_SIZE: number = 30;
  static readonly CAMERA_BG: string = '#0A0A0A';
  static readonly CAMERA_DECK: string = '#161618';
  static readonly FOCUS_AMBER: string = '#FFD60A';
  static readonly SIGNAL_GREEN: string = '#30D158';
  static readonly DANGER: string = '#FF3B30';
  static readonly HAIRLINE: string = '#24FFFFFF';

  static readonly DEFAULT_SETTINGS: AppSettings = {
    themeMode: 'system',
    privacyAccepted: false,
    onboardingDone: false,
    gridMode: 'thirds',
    promptMode: 'vibrate',
    autoShutter: false,
    liveCapsuleEnabled: true,
    autoSaveToGallery: false,
    watermarkEnabled: true,
    watermarkTemplateId: 'wm_classic_blue',
    currentProjectId: 'proj_jinjiang',
    toneId: 'original',
    poseId: 'pose_stand_side',
    zoomLabel: '1x',
    captureMode: 'composition',
    showHistogram: false,
    largeTextMode: false,
    hapticEnabled: true,
    locationEnabled: true,
    networkTimeEnabled: true,
    poseAutoCapture: false,
    membership: 'free',
    memberSince: 0,
    feedbackCount: 0
  };

  static readonly GRID_OPTIONS: GridOption[] = [
    { mode: 'thirds', label: '三分' },
    { mode: 'spiral', label: '螺旋' },
    { mode: 'diagonal', label: '对角' },
    { mode: 'center', label: '中心' },
    { mode: 'skeleton', label: '骨骼' },
    { mode: 'off', label: '无网格' }
  ];

  static readonly TONES: ToneOption[] = [
    { id: 'original', label: '原色' },
    { id: 'vivid', label: '鲜艳' },
    { id: 'bright', label: '明快' },
    { id: 'mono', label: '黑白' }
  ];

  static readonly ZOOMS: ZoomOption[] = [
    { label: '0.5x', focal: '14mm', aperture: 'f/2.2', scale: 1.18 },
    { label: '1x', focal: '24mm', aperture: 'f/1.6', scale: 1.0 },
    { label: '2x', focal: '50mm', aperture: 'f/2.0', scale: 1.24 },
    { label: '3.5x', focal: '85mm', aperture: 'f/2.8', scale: 1.5 }
  ];

  static readonly PROJECT_SEEDS: ProjectSeed[] = [
    {
      name: '锦江三期B2',
      partName: '主体结构 · 12F 梁板',
      address: '成都市锦江区三圣乡 · 锦江三期 B2 地块',
      latitude: 30.5731,
      longitude: 104.0612
    },
    {
      name: '天府大道管廊',
      partName: 'K3+250 综合舱',
      address: '成都市天府大道南段 · 综合管廊 K3 标段',
      latitude: 30.5016,
      longitude: 104.0745
    },
    {
      name: '地铁四号线东段',
      partName: '东延线 · 盾构区间',
      address: '成都市龙泉驿区 · 地铁四号线东延线',
      latitude: 30.5618,
      longitude: 104.2693
    }
  ];

  static readonly LEGAL_DOCS: LegalDoc[] = [
    { key: 'terms', title: '用户协议', file: 'legal/terms.md' },
    { key: 'privacy', title: '隐私政策', file: 'legal/privacy.md' },
    { key: 'collection', title: '个人信息收集清单', file: 'legal/collection.md' },
    { key: 'thirdparty', title: '第三方信息共享清单', file: 'legal/thirdparty.md' },
    { key: 'member', title: '会员服务协议', file: 'legal/member.md' }
  ];

  static readonly WATERMARK_TEMPLATES: WatermarkTemplate[] = [
    {
      id: 'wm_classic_blue', name: '工程蓝底', style: 'CLASSIC_BLUE', position: 'BOTTOM_LEFT',
      opacity: 0.92, showWeather: true, showAltitude: true, showPhotographer: true,
      showNote: true, enableTamperProof: true, isProOnly: false
    },
    {
      id: 'wm_minimal_white', name: '极简白', style: 'MINIMAL_WHITE', position: 'BOTTOM_LEFT',
      opacity: 0.88, showWeather: false, showAltitude: false, showPhotographer: false,
      showNote: false, enableTamperProof: true, isProOnly: false
    },
    {
      id: 'wm_supervisor_red', name: '监理红', style: 'SUPERVISOR_RED', position: 'TOP_LEFT',
      opacity: 0.92, showWeather: true, showAltitude: false, showPhotographer: true,
      showNote: true, enableTamperProof: true, isProOnly: false
    },
    {
      id: 'wm_grid_amber', name: '网格黄', style: 'GRID_AMBER', position: 'BOTTOM_RIGHT',
      opacity: 0.9, showWeather: true, showAltitude: true, showPhotographer: false,
      showNote: false, enableTamperProof: true, isProOnly: false
    },
    {
      id: 'wm_data_strip', name: '数据条', style: 'DATA_STRIP', position: 'BOTTOM_RIGHT',
      opacity: 0.94, showWeather: true, showAltitude: true, showPhotographer: true,
      showNote: false, enableTamperProof: true, isProOnly: false
    },
    {
      id: 'wm_film_frame', name: '胶片边框', style: 'FILM_FRAME', position: 'BOTTOM_LEFT',
      opacity: 0.86, showWeather: false, showAltitude: false, showPhotographer: true,
      showNote: true, enableTamperProof: true, isProOnly: true
    },
    {
      id: 'wm_pure_time', name: '纯时间戳', style: 'PURE_TIME', position: 'BOTTOM_LEFT',
      opacity: 0.8, showWeather: false, showAltitude: false, showPhotographer: false,
      showNote: false, enableTamperProof: false, isProOnly: false
    },
    {
      id: 'wm_note_paper', name: '手写便签', style: 'NOTE_PAPER', position: 'TOP_RIGHT',
      opacity: 0.88, showWeather: true, showAltitude: false, showPhotographer: true,
      showNote: true, enableTamperProof: true, isProOnly: true
    }
  ];
}
