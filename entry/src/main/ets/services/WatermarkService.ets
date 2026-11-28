import { deviceInfo } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { AppConstants } from '../common/Constants';
import {
  PhotoRecord,
  ProofMeta,
  SignatureType,
  TamperProofSignature,
  VerifyResult
} from '../common/Types';
import { HuksSigner } from './HuksSigner';

const LOG_TAG: string = 'ProCamProof';

export class WatermarkService {
  private static canonical(meta: ProofMeta, imageSha256: string, shortCode: string): string {
    return [
      'ProCam/1.0',
      shortCode,
      imageSha256,
      `${meta.capturedAtUtc}`,
      meta.timeSource,
      meta.locationSource,
      meta.latitude.toFixed(6),
      meta.longitude.toFixed(6),
      meta.address,
      meta.projectName,
      meta.partName,
      meta.toneId,
      `${Math.round(meta.compositionScore)}`,
      meta.deviceModel
    ].join('\n');
  }

  static makeShortCode(metadataHash: string): string {
    const upper = metadataHash.toUpperCase();
    const a = upper.substring(0, 4);
    const b = upper.substring(4, 8);
    return `PC-${a}-${b}`;
  }

  static async createProof(filePath: string, meta: ProofMeta, preferredShortCode: string = ''): Promise<TamperProofSignature> {
    const imageSha256 = await HuksSigner.sha256File(filePath);
    let shortCode = preferredShortCode;
    let metadataHash = '';
    if (shortCode.length === 0) {
      const draft = WatermarkService.canonical(meta, imageSha256, 'PC-PENDING');
      metadataHash = await HuksSigner.sha256Text(draft);
      shortCode = WatermarkService.makeShortCode(metadataHash);
    }
    const canonical = WatermarkService.canonical(meta, imageSha256, shortCode);
    metadataHash = await HuksSigner.sha256Text(canonical);
    const payload = new util.TextEncoder().encodeInto(canonical);
    const outcome = await HuksSigner.sign(payload);
    hilog.info(0x0001, LOG_TAG, 'proof %{public}s type=%{public}s', shortCode, outcome.type);
    return {
      version: '1.0',
      shortCode: shortCode,
      imageSha256: imageSha256,
      metadataSha256: metadataHash,
      capturedAtUtc: meta.capturedAtUtc,
      timeSource: meta.timeSource,
      locationSource: meta.locationSource,
      latitude: meta.latitude,
      longitude: meta.longitude,
      address: meta.address,
      projectName: meta.projectName,
      partName: meta.partName,
      deviceKeyAlias: outcome.alias,
      signatureBase64: HuksSigner.base64(outcome.signature),
      signatureType: outcome.type,
      publicKeyFingerprint: outcome.fingerprint
    };
  }

  static async verify(photo: PhotoRecord): Promise<VerifyResult> {
    const proof = photo.tamperProof;
    const now = Date.now();
    if (proof == null || proof.signatureBase64.length === 0) {
      return {
        status: 'NO_SIGNATURE',
        title: '无防伪签名',
        detail: '这张照片未启用 HUKS 防篡改水印，无法进行原图校验。',
        checkedAt: now,
        expectedHash: '',
        actualHash: '',
        shortCode: '',
        signatureType: 'NONE'
      };
    }
    let actualHash = '';
    try {
      actualHash = await HuksSigner.sha256File(photo.filePath);
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'hash file failed: %{public}s', JSON.stringify(e));
      return {
        status: 'FILE_MISSING',
        title: '原图文件缺失',
        detail: '本地成片文件已被移动或删除，无法重新计算图像哈希。',
        checkedAt: now,
        expectedHash: proof.imageSha256,
        actualHash: '',
        shortCode: proof.shortCode,
        signatureType: proof.signatureType
      };
    }
    if (actualHash.toUpperCase() !== proof.imageSha256.toUpperCase()) {
      return {
        status: 'TAMPERED',
        title: '检测到图像被修改',
        detail: '当前文件的 SHA-256 与拍摄时不一致，照片可能被裁剪、压缩或重新编辑。',
        checkedAt: now,
        expectedHash: proof.imageSha256,
        actualHash: actualHash,
        shortCode: proof.shortCode,
        signatureType: proof.signatureType
      };
    }
    const canonical = WatermarkService.canonical({
      capturedAtUtc: proof.capturedAtUtc,
      timeSource: proof.timeSource,
      locationSource: proof.locationSource,
      latitude: proof.latitude,
      longitude: proof.longitude,
      address: proof.address,
      projectName: proof.projectName,
      partName: proof.partName,
      toneId: WatermarkService.toneIdOf(photo),
      compositionScore: photo.compositionScore,
      deviceModel: deviceInfo.marketName ? deviceInfo.marketName : deviceInfo.productModel
    }, proof.imageSha256, proof.shortCode);
    const metadataHash = await HuksSigner.sha256Text(canonical);
    if (metadataHash.toUpperCase() !== proof.metadataSha256.toUpperCase()) {
      return {
        status: 'TAMPERED',
        title: '检测到元数据被修改',
        detail: '时间、项目或部位字段与签名时的记录不一致，校验码已失效。',
        checkedAt: now,
        expectedHash: proof.metadataSha256,
        actualHash: metadataHash,
        shortCode: proof.shortCode,
        signatureType: proof.signatureType
      };
    }
    const payload = new util.TextEncoder().encodeInto(canonical);
    const signature = HuksSigner.fromBase64Safe(proof.signatureBase64);
    const valid = await HuksSigner.verify(payload, signature, proof.signatureType);
    if (!valid) {
      return {
        status: 'SIGNATURE_INVALID',
        title: '签名校验未通过',
        detail: '图像内容与元数据一致，但签名无法用本机公钥验证；请确认照片来自同一设备。',
        checkedAt: now,
        expectedHash: proof.metadataSha256,
        actualHash: metadataHash,
        shortCode: proof.shortCode,
        signatureType: proof.signatureType
      };
    }
    return {
      status: 'VALID',
      title: '原图未修改',
      detail: proof.signatureType === 'HUKS'
        ? 'HUKS 硬件密钥签名与图像哈希完全一致，照片保持拍摄时的原始状态。'
        : '软件签名与图像哈希完全一致。当前设备未提供 HUKS 硬件密钥，签名强度为演示级。',
      checkedAt: now,
      expectedHash: proof.imageSha256,
      actualHash: actualHash,
      shortCode: proof.shortCode,
      signatureType: proof.signatureType
    };
  }

  private static toneIdOf(photo: PhotoRecord): string {
    return photo.toneId.length > 0 ? photo.toneId : 'original';
  }

  static qrPayload(proof: TamperProofSignature): string {
    return `procam://verify?code=${proof.shortCode}&h=${proof.imageSha256.substring(0, 16)}`;
  }

  static signatureLabel(type: SignatureType): string {
    if (type === 'HUKS') return 'HUKS 硬件签名';
    if (type === 'SOFT') return '软件演示签名';
    return '未签名';
  }

  static debugMeta(shortCode: string): string {
    return `${AppConstants.BUNDLE_NAME} · ${shortCode}`;
  }
}
