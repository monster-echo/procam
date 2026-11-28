/** 拍摄模式：构图 / 姿势 / 色卡 / 专业 / 工程水印。 */
export type CaptureMode = 'composition' | 'pose' | 'color' | 'pro' | 'watermark';

/** 取景辅助线：三分 / 黄金螺旋 / 对角线 / 中心 / 骨骼 / 关闭。 */
export type GridMode = 'thirds' | 'spiral' | 'diagonal' | 'center' | 'skeleton' | 'off';

/** 提示方式：关闭 / 仅振动 / 离线语音。 */
export type PromptMode = 'off' | 'vibrate' | 'voice';

/** 主题：跟随系统 / 浅色 / 深色。 */
export type ThemeMode = 'system' | 'light' | 'dark';

/** 会员：免费 / 个人买断 / 团队年费。 */
export type MembershipTier = 'free' | 'pro' | 'team';

/** 水印位置。 */
export type WatermarkPosition = 'TOP_LEFT' | 'TOP_RIGHT' | 'BOTTOM_LEFT' | 'BOTTOM_RIGHT';

/** 水印风格。 */
export type WatermarkStyle = 'CLASSIC_BLUE' | 'MINIMAL_WHITE' | 'SUPERVISOR_RED' | 'GRID_AMBER' | 'DATA_STRIP' | 'FILM_FRAME' | 'PURE_TIME' | 'NOTE_PAPER';

/** 时间来源与定位来源：诚实标注，避免把本地时间伪装成网络时间。 */
export type TimeSource = 'NETWORK' | 'LOCAL';
export type LocationSource = 'GPS' | 'MANUAL' | 'NONE';
export type SignatureType = 'HUKS' | 'SOFT' | 'NONE';

export interface CompositionGuidance {
  timestamp: number;
  subjectDetected: boolean;
  score: number;
  isAligned: boolean;
  directionHint: string;
  hintText: string;
  horizonAngleDeg: number;
  subjectX: number;
  subjectY: number;
  targetX: number;
  targetY: number;
}

export interface ColorCardPreset {
  id: string;
  name: string;
  category: string;
  description: string;
  /** ArkUI Image.colorFilter 使用的 4×5 颜色矩阵。 */
  matrix: number[];
  defaultIntensity: number;
  isProOnly: boolean;
  swatch: string;
}

export interface PoseJoint {
  name: string;
  x: number;
  y: number;
}

export interface PosePreset {
  id: string;
  name: string;
  category: string;
  hint: string;
  joints: PoseJoint[];
  isProOnly: boolean;
}

export interface WatermarkTemplate {
  id: string;
  name: string;
  style: WatermarkStyle;
  position: WatermarkPosition;
  opacity: number;
  showWeather: boolean;
  showAltitude: boolean;
  showPhotographer: boolean;
  showNote: boolean;
  enableTamperProof: boolean;
  isProOnly: boolean;
}

export interface ProjectRecord {
  id: string;
  name: string;
  partName: string;
  address: string;
  latitude: number;
  longitude: number;
  note: string;
  photographer: string;
  weather: string;
  altitude: number;
  active: boolean;
  createdAt: number;
}

export interface TamperProofSignature {
  version: string;
  shortCode: string;
  imageSha256: string;
  metadataSha256: string;
  capturedAtUtc: number;
  timeSource: TimeSource;
  locationSource: LocationSource;
  latitude: number;
  longitude: number;
  address: string;
  projectName: string;
  partName: string;
  deviceKeyAlias: string;
  signatureBase64: string;
  signatureType: SignatureType;
  publicKeyFingerprint: string;
}

export interface PhotoRecord {
  id: string;
  filePath: string;
  createdAt: number;
  mode: CaptureMode;
  toneId: string;
  toneName: string;
  projectId: string;
  projectName: string;
  partName: string;
  width: number;
  height: number;
  compositionScore: number;
  poseId: string;
  watermarkTemplateId: string;
  watermarkVisible: boolean;
  favorite: boolean;
  /** 演示成片：首启种子数据，用于空相册时也能完整体验验真流程。 */
  isDemo: boolean;
  tamperProof: TamperProofSignature | null;
}

export interface AppSettings {
  themeMode: ThemeMode;
  privacyAccepted: boolean;
  onboardingDone: boolean;
  gridMode: GridMode;
  promptMode: PromptMode;
  autoShutter: boolean;
  liveCapsuleEnabled: boolean;
  autoSaveToGallery: boolean;
  watermarkEnabled: boolean;
  watermarkTemplateId: string;
  currentProjectId: string;
  toneId: string;
  poseId: string;
  zoomLabel: string;
  captureMode: CaptureMode;
  showHistogram: boolean;
  largeTextMode: boolean;
  hapticEnabled: boolean;
  locationEnabled: boolean;
  networkTimeEnabled: boolean;
  poseAutoCapture: boolean;
  membership: MembershipTier;
  memberSince: number;
  feedbackCount: number;
}

export interface MonitorSessionState {
  sessionId: string;
  role: string;
  peerDeviceId: string;
  peerDeviceName: string;
  connected: boolean;
  rttMs: number;
  countdownSec: number;
  capturedCount: number;
  mirror: boolean;
  timerSec: number;
  toneId: string;
  lastFocusX: number;
  lastFocusY: number;
}

export interface LocationSnapshot {
  latitude: number;
  longitude: number;
  altitude: number;
  address: string;
  source: LocationSource;
  weather: string;
}

export interface CaptureOutcome {
  success: boolean;
  photo: PhotoRecord | null;
  message: string;
}

export interface SettingsPatch {
  themeMode?: ThemeMode;
  privacyAccepted?: boolean;
  onboardingDone?: boolean;
  gridMode?: GridMode;
  promptMode?: PromptMode;
  autoShutter?: boolean;
  liveCapsuleEnabled?: boolean;
  autoSaveToGallery?: boolean;
  watermarkEnabled?: boolean;
  watermarkTemplateId?: string;
  currentProjectId?: string;
  toneId?: string;
  poseId?: string;
  zoomLabel?: string;
  captureMode?: CaptureMode;
  showHistogram?: boolean;
  largeTextMode?: boolean;
  hapticEnabled?: boolean;
  locationEnabled?: boolean;
  networkTimeEnabled?: boolean;
  poseAutoCapture?: boolean;
  membership?: MembershipTier;
  memberSince?: number;
  feedbackCount?: number;
}

export interface LegalDoc {
  key: string;
  title: string;
  file: string;
}

export interface FormSnapshot {
  projectName: string;
  todayCount: number;
  shortCode: string;
  lastCaptureAt: number;
  signed: boolean;
  updatedAt: number;
}

export interface GridOption {
  mode: GridMode;
  label: string;
}

export interface ToneOption {
  id: string;
  label: string;
}

export interface ZoomOption {
  label: string;
  focal: string;
  aperture: string;
  scale: number;
}

export interface ProjectSeed {
  name: string;
  partName: string;
  address: string;
  latitude: number;
  longitude: number;
}


export type VerifyStatus = 'VALID' | 'TAMPERED' | 'FILE_MISSING' | 'SIGNATURE_INVALID' | 'NO_SIGNATURE';

export interface VerifyResult {
  status: VerifyStatus;
  title: string;
  detail: string;
  checkedAt: number;
  expectedHash: string;
  actualHash: string;
  shortCode: string;
  signatureType: SignatureType;
}

export interface ProofMeta {
  capturedAtUtc: number;
  timeSource: TimeSource;
  locationSource: LocationSource;
  latitude: number;
  longitude: number;
  address: string;
  projectName: string;
  partName: string;
  toneId: string;
  compositionScore: number;
  deviceModel: string;
}
