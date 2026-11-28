import { PoseJoint, PosePreset } from '../common/Types';

interface PoseSeed {
  id: string;
  name: string;
  category: string;
  hint: string;
  template: string;
  pro: boolean;
}

const TEMPLATE_STAND: PoseJoint[] = [
  { name: 'head', x: 0.50, y: 0.18 },
  { name: 'neck', x: 0.50, y: 0.27 },
  { name: 'shoulderL', x: 0.42, y: 0.30 },
  { name: 'shoulderR', x: 0.58, y: 0.30 },
  { name: 'elbowL', x: 0.36, y: 0.44 },
  { name: 'elbowR', x: 0.64, y: 0.44 },
  { name: 'wristL', x: 0.33, y: 0.58 },
  { name: 'wristR', x: 0.67, y: 0.58 },
  { name: 'hip', x: 0.50, y: 0.55 },
  { name: 'kneeL', x: 0.44, y: 0.72 },
  { name: 'kneeR', x: 0.56, y: 0.72 },
  { name: 'ankleL', x: 0.43, y: 0.90 },
  { name: 'ankleR', x: 0.57, y: 0.90 }
];

const TEMPLATE_CONTRAPPOSTO: PoseJoint[] = [
  { name: 'head', x: 0.52, y: 0.18 },
  { name: 'neck', x: 0.51, y: 0.27 },
  { name: 'shoulderL', x: 0.43, y: 0.30 },
  { name: 'shoulderR', x: 0.59, y: 0.32 },
  { name: 'elbowL', x: 0.36, y: 0.43 },
  { name: 'elbowR', x: 0.64, y: 0.46 },
  { name: 'wristL', x: 0.38, y: 0.56 },
  { name: 'wristR', x: 0.62, y: 0.60 },
  { name: 'hip', x: 0.49, y: 0.55 },
  { name: 'kneeL', x: 0.46, y: 0.72 },
  { name: 'kneeR', x: 0.55, y: 0.71 },
  { name: 'ankleL', x: 0.45, y: 0.90 },
  { name: 'ankleR', x: 0.58, y: 0.88 }
];

const TEMPLATE_POCKET: PoseJoint[] = [
  { name: 'head', x: 0.50, y: 0.17 },
  { name: 'neck', x: 0.50, y: 0.26 },
  { name: 'shoulderL', x: 0.41, y: 0.29 },
  { name: 'shoulderR', x: 0.59, y: 0.29 },
  { name: 'elbowL', x: 0.33, y: 0.40 },
  { name: 'elbowR', x: 0.67, y: 0.40 },
  { name: 'wristL', x: 0.40, y: 0.52 },
  { name: 'wristR', x: 0.60, y: 0.52 },
  { name: 'hip', x: 0.50, y: 0.54 },
  { name: 'kneeL', x: 0.45, y: 0.72 },
  { name: 'kneeR', x: 0.55, y: 0.72 },
  { name: 'ankleL', x: 0.44, y: 0.90 },
  { name: 'ankleR', x: 0.56, y: 0.90 }
];

const TEMPLATE_SIT: PoseJoint[] = [
  { name: 'head', x: 0.50, y: 0.22 },
  { name: 'neck', x: 0.50, y: 0.31 },
  { name: 'shoulderL', x: 0.42, y: 0.34 },
  { name: 'shoulderR', x: 0.58, y: 0.34 },
  { name: 'elbowL', x: 0.35, y: 0.46 },
  { name: 'elbowR', x: 0.65, y: 0.46 },
  { name: 'wristL', x: 0.40, y: 0.58 },
  { name: 'wristR', x: 0.60, y: 0.58 },
  { name: 'hip', x: 0.50, y: 0.60 },
  { name: 'kneeL', x: 0.36, y: 0.72 },
  { name: 'kneeR', x: 0.64, y: 0.72 },
  { name: 'ankleL', x: 0.34, y: 0.84 },
  { name: 'ankleR', x: 0.66, y: 0.84 }
];

const TEMPLATE_LEAN: PoseJoint[] = [
  { name: 'head', x: 0.56, y: 0.19 },
  { name: 'neck', x: 0.54, y: 0.28 },
  { name: 'shoulderL', x: 0.46, y: 0.31 },
  { name: 'shoulderR', x: 0.62, y: 0.31 },
  { name: 'elbowL', x: 0.40, y: 0.44 },
  { name: 'elbowR', x: 0.67, y: 0.42 },
  { name: 'wristL', x: 0.44, y: 0.56 },
  { name: 'wristR', x: 0.70, y: 0.54 },
  { name: 'hip', x: 0.55, y: 0.56 },
  { name: 'kneeL', x: 0.48, y: 0.73 },
  { name: 'kneeR', x: 0.62, y: 0.72 },
  { name: 'ankleL', x: 0.45, y: 0.90 },
  { name: 'ankleR', x: 0.66, y: 0.89 }
];

const TEMPLATE_HALF: PoseJoint[] = [
  { name: 'head', x: 0.50, y: 0.20 },
  { name: 'neck', x: 0.50, y: 0.31 },
  { name: 'shoulderL', x: 0.40, y: 0.35 },
  { name: 'shoulderR', x: 0.60, y: 0.35 },
  { name: 'elbowL', x: 0.33, y: 0.50 },
  { name: 'elbowR', x: 0.67, y: 0.50 },
  { name: 'wristL', x: 0.41, y: 0.62 },
  { name: 'wristR', x: 0.60, y: 0.64 },
  { name: 'hip', x: 0.50, y: 0.68 },
  { name: 'kneeL', x: 0.45, y: 0.86 },
  { name: 'kneeR', x: 0.55, y: 0.86 },
  { name: 'ankleL', x: 0.44, y: 1.00 },
  { name: 'ankleR', x: 0.56, y: 1.00 }
];

const TEMPLATE_WALK: PoseJoint[] = [
  { name: 'head', x: 0.50, y: 0.18 },
  { name: 'neck', x: 0.50, y: 0.27 },
  { name: 'shoulderL', x: 0.42, y: 0.30 },
  { name: 'shoulderR', x: 0.58, y: 0.30 },
  { name: 'elbowL', x: 0.33, y: 0.43 },
  { name: 'elbowR', x: 0.67, y: 0.43 },
  { name: 'wristL', x: 0.28, y: 0.54 },
  { name: 'wristR', x: 0.72, y: 0.54 },
  { name: 'hip', x: 0.50, y: 0.55 },
  { name: 'kneeL', x: 0.40, y: 0.70 },
  { name: 'kneeR', x: 0.60, y: 0.74 },
  { name: 'ankleL', x: 0.34, y: 0.86 },
  { name: 'ankleR', x: 0.68, y: 0.92 }
];

function templateFor(key: string): PoseJoint[] {
  if (key === 'contrapposto') return TEMPLATE_CONTRAPPOSTO;
  if (key === 'pocket') return TEMPLATE_POCKET;
  if (key === 'sit') return TEMPLATE_SIT;
  if (key === 'lean') return TEMPLATE_LEAN;
  if (key === 'half') return TEMPLATE_HALF;
  if (key === 'walk') return TEMPLATE_WALK;
  return TEMPLATE_STAND;
}

function shifted(base: PoseJoint[], dx: number, dy: number, spread: number): PoseJoint[] {
  const out: PoseJoint[] = [];
  for (let i = 0; i < base.length; i++) {
    const j = base[i];
    const sx = (j.x - 0.5) * spread + 0.5 + dx;
    out.push({ name: j.name, x: Math.max(0.06, Math.min(0.94, sx)), y: Math.max(0.06, Math.min(0.96, j.y + dy)) });
  }
  return out;
}

const SEEDS: PoseSeed[] = [
  { id: 'pose_stand_side', name: '侧身回眸', category: '站姿', hint: '肩膀侧转 30°，下巴微收，视线回到镜头', template: 'contrapposto', pro: false },
  { id: 'pose_stand_pocket', name: '双手插兜', category: '站姿', hint: '双手插兜，重心落在后腿，肩线放松', template: 'pocket', pro: false },
  { id: 'pose_stand_bag', name: '单手提包', category: '站姿', hint: '一手自然下垂提包，另一手轻扶腰', template: 'contrapposto', pro: false },
  { id: 'pose_stand_hat', name: '扶帽远望', category: '站姿', hint: '一手扶帽檐，身体微微侧向光源', template: 'stand', pro: false },
  { id: 'pose_stand_cross', name: '交叉双臂', category: '站姿', hint: '双臂交叉在胸前，下颌微抬，气场更足', template: 'stand', pro: false },
  { id: 'pose_stand_hair', name: '轻抚发梢', category: '站姿', hint: '手指轻触发梢，手腕放松，别挡住脸', template: 'contrapposto', pro: false },
  { id: 'pose_stand_back', name: '背手站立', category: '站姿', hint: '双手背在身后，挺胸收腹，适合建筑前', template: 'stand', pro: false },
  { id: 'pose_stand_walk', name: '侧身行走', category: '站姿', hint: '迈步瞬间抓拍，前脚掌先落地', template: 'walk', pro: false },
  { id: 'pose_stand_wall', name: '倚墙站立', category: '站姿', hint: '一侧肩膀靠墙，形成稳定三角构图', template: 'lean', pro: false },
  { id: 'pose_stand_toe', name: '单脚点地', category: '站姿', hint: '一只脚脚尖点地，膝盖微屈更显腿长', template: 'contrapposto', pro: true },
  { id: 'pose_sit_step', name: '台阶坐姿', category: '坐姿', hint: '坐在台阶边缘，双腿斜向伸展', template: 'sit', pro: false },
  { id: 'pose_sit_cafe', name: '咖啡馆坐姿', category: '坐姿', hint: '手肘撑桌，手腕轻托下巴', template: 'sit', pro: false },
  { id: 'pose_sit_grass', name: '草地盘腿', category: '坐姿', hint: '盘腿坐，身体前倾，双手放在膝上', template: 'sit', pro: false },
  { id: 'pose_sit_bench', name: '长椅侧坐', category: '坐姿', hint: '侧坐长椅，双腿并拢斜放，回头看向镜头', template: 'sit', pro: true },
  { id: 'pose_sit_hug', name: '抱膝坐', category: '坐姿', hint: '抱住双膝，下巴轻靠膝盖，适合低机位', template: 'sit', pro: true },
  { id: 'pose_lean_rail', name: '栏杆倚靠', category: '倚靠', hint: '手扶栏杆，身体向后倾，留出背景线条', template: 'lean', pro: false },
  { id: 'pose_lean_door', name: '门框倚靠', category: '倚靠', hint: '门框形成天然画框，人物放在三分线上', template: 'lean', pro: false },
  { id: 'pose_lean_tree', name: '树下倚靠', category: '倚靠', hint: '背靠树干，侧脸看向光源', template: 'lean', pro: false },
  { id: 'pose_lean_window', name: '窗边倚靠', category: '倚靠', hint: '窗光从侧面打亮半张脸，保留明暗过渡', template: 'lean', pro: true },
  { id: 'pose_lean_bike', name: '单车倚靠', category: '倚靠', hint: '扶着单车站立，车身与人物形成对角线', template: 'lean', pro: true },
  { id: 'pose_half_chin', name: '托腮半身', category: '半身', hint: '手指自然托腮，别用力挤压脸颊', template: 'half', pro: false },
  { id: 'pose_half_profile', name: '侧脸半身', category: '半身', hint: '侧脸 45°，眼神看向画外留白', template: 'half', pro: false },
  { id: 'pose_half_back', name: '回头半身', category: '半身', hint: '背对镜头回头，肩颈线条更舒展', template: 'half', pro: false },
  { id: 'pose_half_shoulder', name: '手搭肩半身', category: '半身', hint: '一手轻搭对侧肩膀，形成封闭构图', template: 'half', pro: true },
  { id: 'pose_half_pray', name: '双手合十', category: '半身', hint: '双手合十靠近下巴，适合安静氛围', template: 'half', pro: true },
  { id: 'pose_group_side', name: '并肩合影', category: '合影', hint: '两人肩线错开一拳距离，不要完全平行', template: 'stand', pro: false },
  { id: 'pose_group_stagger', name: '前后错位', category: '合影', hint: '一前一后错开半步，画面更有层次', template: 'stand', pro: false },
  { id: 'pose_group_hand', name: '牵手合影', category: '合影', hint: '牵手自然下垂，避免手臂挡住腰线', template: 'walk', pro: false },
  { id: 'pose_group_back', name: '背靠背', category: '合影', hint: '背靠背站立，两人视线看向不同方向', template: 'stand', pro: true },
  { id: 'pose_group_three', name: '三人错位', category: '合影', hint: '中间人物略靠后，两侧人物形成包围', template: 'stand', pro: true },
  { id: 'pose_group_family', name: '家庭合影', category: '合影', hint: '高个子在后、孩子在前，视线高度统一', template: 'stand', pro: true },
  { id: 'pose_jump', name: '跳跃抓拍', category: '合影', hint: '起跳前先数三拍，选择最高点连拍', template: 'walk', pro: true }
];

const POSES: PosePreset[] = [];

for (let i = 0; i < SEEDS.length; i++) {
  const s = SEEDS[i];
  const base = templateFor(s.template);
  const dx = ((i % 5) - 2) * 0.006;
  const dy = ((i % 3) - 1) * 0.004;
  const spread = 0.98 + (i % 4) * 0.012;
  POSES.push({
    id: s.id,
    name: s.name,
    category: s.category,
    hint: s.hint,
    joints: shifted(base, dx, dy, spread),
    isProOnly: s.pro
  });
}

export class PoseLibrary {
  static all(): PosePreset[] {
    return POSES;
  }

  static byId(id: string): PosePreset {
    for (let i = 0; i < POSES.length; i++) {
      if (POSES[i].id === id) return POSES[i];
    }
    return POSES[0];
  }

  static categories(): string[] {
    return ['全部', '站姿', '坐姿', '倚靠', '半身', '合影'];
  }

  static inCategory(category: string): PosePreset[] {
    if (category === '全部') return POSES;
    return POSES.filter((p: PosePreset) => p.category === category);
  }

  static freeCount(): number {
    let n = 0;
    for (let i = 0; i < POSES.length; i++) {
      if (!POSES[i].isProOnly) n++;
    }
    return n;
  }

  static scoreFor(poseId: string, alignment: number, distanceRatio: number): number {
    const pose = PoseLibrary.byId(poseId);
    let base = 58 + alignment * 0.34;
    if (pose.category === '坐姿' || pose.category === '倚靠') base -= 3;
    if (pose.category === '半身') base += 2;
    base -= distanceRatio * 14;
    return Math.max(32, Math.min(99, Math.round(base)));
  }
}
