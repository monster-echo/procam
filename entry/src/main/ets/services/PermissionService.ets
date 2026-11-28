import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const LOG_TAG: string = 'ProCamPerm';

export class PermissionService {
  static async isGranted(context: common.UIAbilityContext, permission: Permissions): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const status = await atManager.checkAccessToken(context.applicationInfo.accessTokenId, permission);
      return status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
    } catch (_e) {
      return false;
    }
  }

  static async request(context: common.UIAbilityContext, permissions: Permissions[]): Promise<boolean[]> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(context, permissions);
      const out: boolean[] = [];
      for (let i = 0; i < permissions.length; i++) {
        out.push(result.authResults.length > i && result.authResults[i] === 0);
      }
      hilog.info(0x0001, LOG_TAG, 'request %{public}s -> %{public}s', permissions.join(','), out.join(','));
      return out;
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'request failed: %{public}s', JSON.stringify(e));
      const out: boolean[] = [];
      for (let i = 0; i < permissions.length; i++) out.push(false);
      return out;
    }
  }

  static async ensureCamera(context: common.UIAbilityContext): Promise<boolean> {
    const perm: Permissions = 'ohos.permission.CAMERA';
    if (await PermissionService.isGranted(context, perm)) return true;
    const res = await PermissionService.request(context, [perm]);
    return res.length > 0 && res[0];
  }

  static async ensureLocation(context: common.UIAbilityContext): Promise<boolean> {
    const perms: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION', 'ohos.permission.LOCATION'];
    if (await PermissionService.isGranted(context, perms[1])) return true;
    const res = await PermissionService.request(context, perms);
    return res.length > 0 && res[0];
  }

  static async ensureDistributed(context: common.UIAbilityContext): Promise<boolean> {
    const perm: Permissions = 'ohos.permission.DISTRIBUTED_DATASYNC';
    if (await PermissionService.isGranted(context, perm)) return true;
    const res = await PermissionService.request(context, [perm]);
    return res.length > 0 && res[0];
  }
}
