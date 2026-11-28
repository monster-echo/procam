import { common } from '@kit.AbilityKit';
import { MembershipTier } from '../common/Types';

export interface IapPlan {
  id: string;
  title: string;
  price: string;
  originalPrice: string;
  badge: string;
  description: string;
  tier: MembershipTier;
}

export interface IapResult {
  success: boolean;
  message: string;
  tier: MembershipTier;
}

export class IapService {
  static readonly PLANS: IapPlan[] = [
    {
      id: 'procam_pro_lifetime',
      title: '专业买断',
      price: '¥28',
      originalPrice: '¥48',
      badge: '早鸟 ¥18',
      description: '一次性买断 · 同华为账号多端通用',
      tier: 'pro'
    },
    {
      id: 'procam_team_yearly',
      title: '团队年费',
      price: '¥199',
      originalPrice: '',
      badge: '5 人起',
      description: '模板下发 · 团队归档 · PC 端验收报告',
      tier: 'team'
    }
  ];

  /**
   * 当前工程是可独立编译的 OpenHarmony 构建，不包含 HMS IAP Kit。
   * 正式 HarmonyOS 上架版本在 build-profile 切回 HarmonyOS SDK 后，
   * 将本方法替换为 IapKit.queryProducts / purchase 即可；UI 无需改动。
   */
  static isSupported(): boolean {
    return false;
  }

  static async purchase(context: common.UIAbilityContext, plan: IapPlan): Promise<IapResult> {
    if (IapService.isSupported()) {
      return { success: false, message: '请在 HarmonyOS 构建中接入 IAP Kit 完成支付', tier: 'free' };
    }
    return { success: true, message: '已开启本地体验权益（开发构建）', tier: plan.tier };
  }

  static async restore(context: common.UIAbilityContext): Promise<IapResult> {
    return { success: false, message: '当前构建未接入华为 IAP，恢复购买在正式版可用', tier: 'free' };
  }
}
