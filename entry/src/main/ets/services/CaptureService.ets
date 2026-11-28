import { common } from '@kit.AbilityKit';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  CaptureMode,
  CaptureOutcome,
  CompositionGuidance,
  LocationSnapshot,
  PhotoRecord,
  ProjectRecord,
  TamperProofSignature,
  WatermarkTemplate
} from '../common/Types';
import { AppStore } from './AppStore';
import { TimeSnapshot } from './TimeService';
import { WatermarkService } from './WatermarkService';

const LOG_TAG: string = 'ProCamCapture';

export interface CaptureOptions {
  pixelMap: image.PixelMap;
  mode: CaptureMode;
  toneId: string;
  toneName: string;
  project: ProjectRecord;
  template: WatermarkTemplate;
  guidance: CompositionGuidance;
  poseId: string;
  location: LocationSnapshot;
  time: TimeSnapshot;
  watermarkVisible: boolean;
}

export class CaptureService {
  static photosDir(context: common.UIAbilityContext): string {
    const dir = `${context.filesDir}/photos`;
    try {
      fs.mkdirSync(dir);
    } catch (_e) {
      // exists
    }
    return dir;
  }

  static async savePixelMap(context: common.UIAbilityContext, pixelMap: image.PixelMap): Promise<string> {
    const dir = CaptureService.photosDir(context);
    const path = `${dir}/PC_${Date.now()}_${Math.floor(Math.random() * 900 + 100)}.jpg`;
    let packer: image.ImagePacker | null = null;
    try {
      packer = image.createImagePacker();
      const bytes = await packer.packToData(pixelMap, { format: 'image/jpeg', quality: 94 });
      const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, bytes);
      fs.closeSync(file.fd);
      return path;
    } finally {
      if (packer != null) {
        packer.release().catch(() => {});
      }
    }
  }

  static async fallbackPixelMap(context: common.UIAbilityContext): Promise<image.PixelMap> {
    const raw = context.resourceManager.getRawFileContentSync('demo/scene_gallery.jpg');
    const source = image.createImageSource(raw.buffer);
    try {
      const options: image.DecodingOptions = {
        desiredSize: { width: 1080, height: 1440 }
      };
      return await source.createPixelMap(options);
    } finally {
      source.release().catch(() => {});
    }
  }

  static async capture(context: common.UIAbilityContext, options: CaptureOptions): Promise<CaptureOutcome> {
    let path = '';
    try {
      path = await CaptureService.savePixelMap(context, options.pixelMap);
    } catch (e) {
      hilog.error(0x0001, LOG_TAG, 'save snapshot failed: %{public}s', JSON.stringify(e));
      return { success: false, photo: null, message: '成片写入失败，请重试' };
    }
    let width = 1080;
    let height = 1440;
    try {
      const info = await options.pixelMap.getImageInfo();
      width = info.size.width;
      height = info.size.height;
    } catch (_e) {
      // keep defaults
    }
    let proof: TamperProofSignature | null = null;
    if (options.watermarkVisible && options.template.enableTamperProof) {
      proof = await WatermarkService.createProof(path, {
        capturedAtUtc: options.time.ms,
        timeSource: options.time.source,
        locationSource: options.location.source,
        latitude: options.location.latitude,
        longitude: options.location.longitude,
        address: options.location.address,
        projectName: options.project.name,
        partName: options.project.partName,
        toneId: options.toneId,
        compositionScore: options.guidance.score,
        deviceModel: deviceInfo.marketName ? deviceInfo.marketName : deviceInfo.productModel
      });
    }
    const photo: PhotoRecord = {
      id: `photo_${Date.now()}_${Math.floor(Math.random() * 900 + 100)}`,
      filePath: path,
      createdAt: options.time.ms,
      mode: options.mode,
      toneId: options.toneId,
      toneName: options.toneName,
      projectId: options.project.id,
      projectName: options.project.name,
      partName: options.project.partName,
      width: width,
      height: height,
      compositionScore: options.guidance.score,
      poseId: options.poseId,
      watermarkTemplateId: options.template.id,
      watermarkVisible: options.watermarkVisible,
      favorite: false,
      isDemo: false,
      tamperProof: proof
    };
    const store = AppStore.getInstance();
    await store.addPhoto(photo);
    if (store.settings.autoSaveToGallery) {
      await CaptureService.saveToGallery(context, photo);
    }
    return { success: true, photo: photo, message: proof != null ? '已保存 · 防伪签名已写入' : '已保存到 ProCam 相册' };
  }

  static async saveToGallery(context: common.UIAbilityContext, photo: PhotoRecord): Promise<boolean> {
    try {
      const helper = photoAccessHelper.getPhotoAccessHelper(context);
      const title = `ProCam_${photo.id}`;
      const created = await helper.showAssetsCreationDialog(
        [fileUri.getUriFromPath(photo.filePath)],
        [{ title: title, fileNameExtension: 'jpg', photoType: photoAccessHelper.PhotoType.IMAGE }]
      );
      return created.length > 0;
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'save to gallery failed: %{public}s', JSON.stringify(e));
      return false;
    }
  }

  static async deleteFile(photo: PhotoRecord): Promise<void> {
    try {
      fs.unlinkSync(photo.filePath);
    } catch (_e) {
      // ignore
    }
  }
}
