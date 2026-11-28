import { common } from '@kit.AbilityKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { huks } from '@kit.UniversalKeystoreKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { AppConstants } from '../common/Constants';
import { SignatureType } from '../common/Types';

const LOG_TAG: string = 'ProCamHUKS';
const SOFT_SECRET_KEY: string = 'soft_sign_secret_v1';

export interface SignOutcome {
  signature: Uint8Array;
  type: SignatureType;
  fingerprint: string;
  alias: string;
}

export class HuksSigner {
  private static context: common.UIAbilityContext | null = null;
  private static keyReady: boolean = false;
  private static keyFailed: boolean = false;
  private static publicKeyDer: Uint8Array | null = null;
  private static fingerprintCache: string = '';
  private static softSecretCache: string = '';

  static init(context: common.UIAbilityContext): void {
    HuksSigner.context = context;
  }

  private static encoder(): util.TextEncoder {
    return new util.TextEncoder();
  }

  private static toBase64(bytes: Uint8Array): string {
    return new util.Base64Helper().encodeToStringSync(bytes);
  }

  private static fromBase64(text: string): Uint8Array {
    return new util.Base64Helper().decodeSync(text);
  }

  static toHex(bytes: Uint8Array): string {
    let out = '';
    for (let i = 0; i < bytes.length; i++) {
      out += bytes[i].toString(16).padStart(2, '0');
    }
    return out;
  }

  static base64(bytes: Uint8Array): string {
    return HuksSigner.toBase64(bytes);
  }

  static fromBase64Safe(text: string): Uint8Array {
    try {
      return HuksSigner.fromBase64(text);
    } catch (_e) {
      return new Uint8Array(0);
    }
  }

  static bytesOfUnit8(value: Uint8Array): Uint8Array {
    return value;
  }

  static async sha256(data: Uint8Array): Promise<Uint8Array> {
    const md = cryptoFramework.createMd('SHA256');
    await md.update({ data: data });
    const digest = await md.digest();
    return digest.data;
  }

  static async sha256Text(text: string): Promise<string> {
    const bytes = HuksSigner.encoder().encodeInto(text);
    return HuksSigner.toHex(await HuksSigner.sha256(bytes));
  }

  static async sha256File(filePath: string): Promise<string> {
    const md = cryptoFramework.createMd('SHA256');
    const file = fs.openSync(filePath, fs.OpenMode.READ_ONLY);
    try {
      const buffer = new ArrayBuffer(64 * 1024);
      let read = 0;
      do {
        read = fs.readSync(file.fd, buffer);
        if (read > 0) {
          const chunk = new Uint8Array(buffer.slice(0, read));
          await md.update({ data: chunk });
        }
      } while (read > 0);
      const digest = await md.digest();
      return HuksSigner.toHex(digest.data);
    } finally {
      fs.closeSync(file.fd);
    }
  }

  private static async ensureKey(): Promise<boolean> {
    if (HuksSigner.keyReady) return true;
    if (HuksSigner.keyFailed) return false;
    try {
      const check: huks.HuksOptions = { properties: [] };
      const exists = await huks.isKeyItemExist(AppConstants.HUKS_ALIAS, check);
      if (!exists) {
        const properties: huks.HuksParam[] = [
          { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC },
          { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256 },
          {
            tag: huks.HuksTag.HUKS_TAG_PURPOSE,
            value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
          },
          { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 },
          { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE }
        ];
        await huks.generateKeyItem(AppConstants.HUKS_ALIAS, { properties: properties });
      }
      HuksSigner.keyReady = true;
      return true;
    } catch (e) {
      HuksSigner.keyFailed = true;
      hilog.warn(0x0001, LOG_TAG, 'HUKS key unavailable: %{public}s', JSON.stringify(e));
      return false;
    }
  }

  private static async exportPublicKey(): Promise<Uint8Array | null> {
    if (HuksSigner.publicKeyDer != null) return HuksSigner.publicKeyDer;
    try {
      const options: huks.HuksOptions = {
        properties: [{ tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC }]
      };
      const result = await huks.exportKeyItem(AppConstants.HUKS_ALIAS, options);
      if (result.outData) {
        HuksSigner.publicKeyDer = result.outData;
        return result.outData;
      }
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'export public key failed: %{public}s', JSON.stringify(e));
    }
    return null;
  }

  private static async fingerprint(): Promise<string> {
    if (HuksSigner.fingerprintCache.length > 0) return HuksSigner.fingerprintCache;
    const pub = await HuksSigner.exportPublicKey();
    if (pub == null) return '';
    const digest = await HuksSigner.sha256(pub);
    HuksSigner.fingerprintCache = HuksSigner.toHex(digest).substring(0, 16).toUpperCase();
    return HuksSigner.fingerprintCache;
  }

  private static softSecret(): string {
    if (HuksSigner.softSecretCache.length > 0) return HuksSigner.softSecretCache;
    try {
      if (HuksSigner.context != null) {
        const store = preferences.getPreferencesSync(HuksSigner.context, { name: AppConstants.PREFS_NAME });
        let secret = store.getSync(SOFT_SECRET_KEY, '') as string;
        if (secret.length === 0) {
          const bytes = new Uint8Array(32);
          for (let i = 0; i < bytes.length; i++) bytes[i] = Math.floor(Math.random() * 256);
          secret = HuksSigner.toBase64(bytes);
          store.putSync(SOFT_SECRET_KEY, secret);
          store.flush().catch(() => {});
        }
        HuksSigner.softSecretCache = secret;
        return secret;
      }
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'soft secret unavailable: %{public}s', JSON.stringify(e));
    }
    HuksSigner.softSecretCache = 'procam-local-demo-secret-v1';
    return HuksSigner.softSecretCache;
  }

  static async softSign(data: Uint8Array): Promise<Uint8Array> {
    const secret = HuksSigner.encoder().encodeInto(HuksSigner.softSecret());
    const joined = new Uint8Array(secret.length + data.length);
    joined.set(secret, 0);
    joined.set(data, secret.length);
    return await HuksSigner.sha256(joined);
  }

  static async sign(data: Uint8Array): Promise<SignOutcome> {
    const hasKey = await HuksSigner.ensureKey();
    if (hasKey) {
      try {
        const properties: huks.HuksParam[] = [
          { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC },
          { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN },
          { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 },
          { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE }
        ];
        const session = await huks.initSession(AppConstants.HUKS_ALIAS, { properties: properties });
        const result = await huks.finishSession(session.handle, { properties: properties, inData: data });
        if (result.outData && result.outData.length > 0) {
          return {
            signature: result.outData,
            type: 'HUKS',
            fingerprint: await HuksSigner.fingerprint(),
            alias: AppConstants.HUKS_ALIAS
          };
        }
      } catch (e) {
        hilog.warn(0x0001, LOG_TAG, 'HUKS sign failed, soft fallback: %{public}s', JSON.stringify(e));
      }
    }
    return {
      signature: await HuksSigner.softSign(data),
      type: 'SOFT',
      fingerprint: 'SOFTWARE',
      alias: AppConstants.HUKS_ALIAS
    };
  }

  static async verify(data: Uint8Array, signature: Uint8Array, type: SignatureType): Promise<boolean> {
    if (type === 'SOFT') {
      const expected = await HuksSigner.softSign(data);
      if (expected.length !== signature.length) return false;
      let diff = 0;
      for (let i = 0; i < expected.length; i++) diff |= expected[i] ^ signature[i];
      return diff === 0;
    }
    if (type !== 'HUKS') return false;
    try {
      const pub = await HuksSigner.exportPublicKey();
      if (pub == null) return false;
      const generator = cryptoFramework.createAsyKeyGenerator('ECC256');
      const keyPair = await generator.convertKey({ data: pub }, null);
      const verifier = cryptoFramework.createVerify('ECC256|SHA256');
      await verifier.init(keyPair.pubKey);
      return await verifier.verify({ data: data }, { data: signature });
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'verify failed: %{public}s', JSON.stringify(e));
      return false;
    }
  }

  static async deleteKey(): Promise<void> {
    try {
      await huks.deleteKeyItem(AppConstants.HUKS_ALIAS, { properties: [] });
    } catch (_e) {
      // Key may not exist
    }
    HuksSigner.keyReady = false;
    HuksSigner.keyFailed = false;
    HuksSigner.publicKeyDer = null;
    HuksSigner.fingerprintCache = '';
  }
}
