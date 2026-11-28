import { ColorCardPreset } from '../common/Types';

const IDENTITY: number[] = [
  1, 0, 0, 0, 0,
  0, 1, 0, 0, 0,
  0, 0, 1, 0, 0,
  0, 0, 0, 1, 0
];

function saturationMatrix(s: number): number[] {
  const lr = 0.2126;
  const lg = 0.7152;
  const lb = 0.0722;
  return [
    lr + (1 - lr) * s, lg - lg * s, lb - lb * s, 0, 0,
    lr - lr * s, lg + (1 - lg) * s, lb - lb * s, 0, 0,
    lr - lr * s, lg - lg * s, lb + (1 - lb) * s, 0, 0,
    0, 0, 0, 1, 0
  ];
}

function contrastMatrix(c: number): number[] {
  const o = 0.5 * (1 - c);
  return [
    c, 0, 0, 0, o,
    0, c, 0, 0, o,
    0, 0, c, 0, o,
    0, 0, 0, 1, 0
  ];
}

function offsetMatrix(r: number, g: number, b: number): number[] {
  return [
    1, 0, 0, 0, r,
    0, 1, 0, 0, g,
    0, 0, 1, 0, b,
    0, 0, 0, 1, 0
  ];
}

function channelMatrix(r: number, g: number, b: number): number[] {
  return [
    r, 0, 0, 0, 0,
    0, g, 0, 0, 0,
    0, 0, b, 0, 0,
    0, 0, 0, 1, 0
  ];
}

function monochromeMatrix(): number[] {
  return [
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0
  ];
}

/** 先应用 a，再应用 b：返回 b·a 的 4×5 仿射合成。 */
function compose(b: number[], a: number[]): number[] {
  const out: number[] = new Array<number>(20).fill(0);
  for (let row = 0; row < 4; row++) {
    for (let col = 0; col < 5; col++) {
      let v = 0;
      if (col < 4) {
        for (let k = 0; k < 4; k++) {
          v += b[row * 5 + k] * a[k * 5 + col];
        }
      } else {
        v = b[row * 5 + 4];
        for (let k = 0; k < 4; k++) {
          v += b[row * 5 + k] * a[k * 5 + 4];
        }
      }
      out[row * 5 + col] = v;
    }
  }
  return out;
}

function look(sat: number, contrast: number, bright: number, rTint: number, gTint: number, bTint: number, rScale: number, gScale: number, bScale: number, mono: boolean): number[] {
  let m: number[] = mono ? monochromeMatrix() : saturationMatrix(sat);
  m = compose(contrastMatrix(contrast), m);
  m = compose(channelMatrix(rScale, gScale, bScale), m);
  m = compose(offsetMatrix(rTint + bright, gTint + bright, bTint + bright), m);
  return m;
}

function preset(id: string, name: string, category: string, description: string, matrix: number[], swatch: string, pro: boolean): ColorCardPreset {
  return {
    id: id,
    name: name,
    category: category,
    description: description,
    matrix: matrix,
    defaultIntensity: 0.85,
    isProOnly: pro,
    swatch: swatch
  };
}

const BASE: ColorCardPreset[] = [
  preset('original', '原色', '基础', '不做任何色彩偏移，保留传感器原始影调', IDENTITY, '#9AA3AE', false),
  preset('vivid', '鲜艳', '基础', '提高饱和度与微对比，适合花草、建筑与旅行', look(1.42, 1.08, 0.01, 0, 0, 0, 1.02, 1.0, 0.98, false), '#E8A33D', false),
  preset('bright', '明快', '基础', '抬亮暗部、降低黑场，适合阴天与室内', look(1.12, 0.96, 0.06, 0.01, 0.01, 0.0, 1.0, 1.0, 1.0, false), '#F2D07A', false),
  preset('mono', '黑白', '基础', '经典银盐灰阶，保留高光层次', look(0, 1.22, 0.0, 0.0, 0.0, 0.0, 1, 1, 1, true), '#D8D8D8', false),
  preset('xmage_natural', 'XMAGE 自然', 'XMAGE', '华为 XMAGE 自然影调：肤色柔和、暗部通透', look(1.06, 1.04, 0.005, 0.01, 0.004, -0.004, 1.0, 1.0, 1.0, false), '#7E8B78', false),
  preset('xmage_film', 'XMAGE 胶片', 'XMAGE', '暖调胶片：奶油高光与青绿阴影', look(0.94, 1.06, 0.015, 0.025, 0.012, -0.012, 1.03, 1.0, 0.96, false), '#B38B62', false),
  preset('xmage_cinema', 'XMAGE 电影', 'XMAGE', '青橙电影感，压低高光并保留肤色', look(1.18, 1.12, -0.015, -0.012, 0.006, 0.03, 1.02, 0.99, 0.96, false), '#3E6B72', false),
  preset('xmage_vivid', 'XMAGE 鲜艳', 'XMAGE', '华为鲜艳模式，建筑与晚霞更抓眼', look(1.55, 1.12, 0.0, 0.01, 0.0, -0.01, 1.02, 1.0, 0.97, false), '#D95B43', false),
  preset('xmage_mono', 'XMAGE 黑白', 'XMAGE', '高反差黑白，突出结构与光影', look(0, 1.38, -0.01, 0, 0, 0, 1, 1, 1, true), '#B8B8B8', false),
  preset('warm_sun', '暖阳', '暖调', '金色时刻的暖阳，适合人像与黄昏', look(1.1, 1.02, 0.025, 0.035, 0.015, -0.02, 1.04, 1.0, 0.94, false), '#E5A75B', false),
  preset('cool_blue', '冷蓝', '冷调', '清透冷蓝，适合城市夜景与水景', look(1.08, 1.05, -0.005, -0.02, 0.005, 0.04, 0.96, 1.0, 1.05, false), '#6E8FA8', false),
  preset('faded', '褪色', '风格', '低饱和褪色胶片，适合日常记录', look(0.72, 0.9, 0.035, 0.012, 0.008, 0.012, 0.98, 0.98, 0.98, false), '#A89C8B', false),
  preset('noir', '暗夜', '风格', '深黑与银灰的高对比夜景', look(0, 1.55, -0.025, 0, 0, 0.005, 1, 1, 1.02, true), '#5C5C60', true),
  preset('forest', '森林', '风格', '潮湿森林的深绿与青苔色', look(1.06, 1.05, -0.005, -0.022, 0.02, -0.012, 0.96, 1.03, 0.98, false), '#4E6B4A', true),
  preset('rose', '玫瑰', '风格', '柔和玫瑰粉，适合甜品与肤色', look(1.08, 1.0, 0.02, 0.035, 0.005, 0.015, 1.02, 0.98, 1.0, false), '#C98A8F', true),
  preset('teal_orange', '青橙', '风格', '电影青橙分离色，主体更立体', look(1.28, 1.14, -0.005, 0.025, 0.0, -0.02, 1.02, 0.99, 1.06, false), '#C57A4E', true),
  preset('film_400', '胶片 400', '胶片', '经典日光胶片，颗粒感与宽容度', look(0.9, 1.02, 0.012, 0.02, 0.012, -0.015, 1.03, 1.0, 0.95, false), '#B59A78', true),
  preset('film_portra', 'Portra 人像', '胶片', '柔滑肤色与奶油高光，人像首选', look(0.86, 0.98, 0.02, 0.025, 0.012, 0.005, 1.02, 1.0, 0.98, false), '#D6B49A', true),
  preset('film_cinestill', 'Cinestill 800', '胶片', '夜景钨丝灯胶片，红晕与冷阴影', look(1.12, 1.08, -0.01, 0.03, -0.005, 0.02, 1.04, 0.98, 1.02, false), '#A65C5C', true),
  preset('film_velvia', 'Velvia 风光', '胶片', '高饱和风光胶片，适合山野与晚霞', look(1.48, 1.12, -0.005, 0.012, 0.0, -0.012, 1.03, 1.0, 0.98, false), '#6B8E5A', true),
  preset('film_acros', 'Acros 黑白', '胶片', '细腻灰阶与深黑，建筑与街拍', look(0, 1.3, 0.0, 0.0, 0.0, 0.008, 1, 1, 1, true), '#8F8F92', true),
  preset('film_ektar', 'Ektar 100', '胶片', '浓郁红蓝与干净高光，户外人像', look(1.32, 1.08, 0.01, 0.018, 0.0, 0.0, 1.04, 1.0, 1.0, false), '#B45A56', true),
  preset('dusk_purple', '暮紫', '冷调', '黄昏后的紫蓝天空，适合城市剪影', look(1.14, 1.06, -0.005, 0.012, -0.005, 0.035, 1.02, 0.98, 1.04, false), '#6F6488', true),
  preset('amber_night', '琥珀夜', '暖调', '钨丝灯下的琥珀色夜景', look(1.16, 1.1, -0.015, 0.04, 0.015, -0.025, 1.05, 1.0, 0.92, false), '#9A6B35', true),
  preset('moss', '苔藓', '风格', '低饱和苔藓绿，适合植物与静物', look(0.82, 1.02, 0.005, -0.02, 0.018, -0.012, 0.97, 1.02, 0.98, false), '#6E7A5C', true),
  preset('clay', '陶土', '风格', '温暖陶土色，适合手作与建筑', look(0.94, 1.04, 0.012, 0.032, 0.012, -0.018, 1.03, 1.0, 0.96, false), '#A9745A', true),
  preset('ink', '水墨', '风格', '去色偏青的低对比水墨感', look(0.22, 0.94, 0.02, -0.005, 0.005, 0.012, 0.99, 1.0, 1.02, false), '#7A858C', true),
  preset('sakura', '樱', '风格', '轻柔粉白，适合春日与花卉', look(0.92, 0.96, 0.045, 0.03, 0.018, 0.022, 1.02, 1.0, 1.0, false), '#D9A8B2', true),
  preset('desert', '荒原', '风格', '沙丘与岩石的暖灰调', look(0.9, 1.06, 0.008, 0.028, 0.018, -0.005, 1.02, 0.99, 0.98, false), '#B28E6A', true),
  preset('glacier', '冰川', '冷调', '高亮冷白，适合雪山与极简建筑', look(0.78, 1.12, 0.03, -0.015, 0.005, 0.03, 0.98, 1.0, 1.04, false), '#A7C2CF', true),
  preset('sepia', '旧照片', '风格', '棕褐旧照片，适合档案与回忆', look(0.3, 1.05, 0.015, 0.06, 0.035, -0.01, 1.05, 1.0, 0.9, false), '#A0805C', true),
  preset('cyanotype', '蓝晒', '风格', '普鲁士蓝单色，适合植物标本', look(0.2, 1.1, 0.0, -0.02, 0.005, 0.07, 0.92, 0.98, 1.08, false), '#39607A', true),
  preset('neon', '霓虹', '风格', '高饱和霓虹，适合夜市与赛博场景', look(1.7, 1.2, -0.01, 0.02, -0.01, 0.03, 1.04, 0.98, 1.05, false), '#8A4FBF', true),
  preset('pastel', '马卡龙', '风格', '低对比马卡龙色，适合甜品与静物', look(0.86, 0.88, 0.055, 0.02, 0.018, 0.025, 1.0, 1.0, 1.0, false), '#D6B8C8', true),
  preset('bronze', '古铜', '暖调', '古铜肤色与深棕阴影，适合人像', look(1.02, 1.08, -0.005, 0.03, 0.012, -0.02, 1.04, 1.0, 0.94, false), '#9C7452', true),
  preset('silver', '银盐', '胶片', '冷银盐灰阶，层次细腻', look(0, 1.16, 0.02, -0.005, 0.0, 0.01, 1, 1, 1, true), '#B4BCC4', true),
  preset('sunset_red', '落日红', '暖调', '浓烈落日红，适合天空与剪影', look(1.24, 1.12, 0.0, 0.045, 0.005, -0.025, 1.06, 1.0, 0.92, false), '#C2573F', true),
  preset('ocean', '深海', '冷调', '深海青蓝与压低的高光', look(1.1, 1.06, -0.01, -0.02, 0.01, 0.045, 0.95, 1.0, 1.06, false), '#3F7180', true),
  preset('military', '军绿', '风格', '低饱和军绿与硬朗对比', look(0.66, 1.12, -0.005, -0.012, 0.02, -0.02, 0.99, 1.02, 0.96, false), '#68705A', true)
];

export class ColorCardLibrary {
  static all(): ColorCardPreset[] {
    return BASE;
  }

  static byId(id: string): ColorCardPreset {
    for (let i = 0; i < BASE.length; i++) {
      if (BASE[i].id === id) return BASE[i];
    }
    return BASE[0];
  }

  static freeCount(): number {
    let n = 0;
    for (let i = 0; i < BASE.length; i++) {
      if (!BASE[i].isProOnly) n++;
    }
    return n;
  }

  static categories(): string[] {
    return ['全部', '基础', 'XMAGE', '胶片', '暖调', '冷调', '风格'];
  }

  static inCategory(category: string): ColorCardPreset[] {
    if (category === '全部') return BASE;
    return BASE.filter((item: ColorCardPreset) => item.category === category);
  }

  static matrixFor(id: string, intensity: number): number[] {
    const target = ColorCardLibrary.byId(id);
    if (id === 'original') return IDENTITY;
    const t = Math.max(0, Math.min(1, intensity));
    const out: number[] = new Array<number>(20).fill(0);
    for (let i = 0; i < 20; i++) {
      const row = Math.floor(i / 5);
      const col = i % 5;
      if (col === 4) {
        out[i] = IDENTITY[i] + (target.matrix[i] - IDENTITY[i]) * t;
      } else {
        const diag = row === col ? 1 : 0;
        out[i] = diag + (target.matrix[i] - diag) * t;
      }
    }
    return out;
  }
}
