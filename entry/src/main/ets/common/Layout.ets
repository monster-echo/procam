export type BreakpointType = 'sm' | 'md' | 'lg' | 'xl';

export class Layout {
  static readonly SM_MAX: number = 600;
  static readonly MD_MAX: number = 840;
  static readonly LG_MAX: number = 1440;

  static resolve(widthVp: number): BreakpointType {
    if (widthVp < Layout.SM_MAX) return 'sm';
    if (widthVp < Layout.MD_MAX) return 'md';
    if (widthVp < Layout.LG_MAX) return 'lg';
    return 'xl';
  }

  static isWide(bp: BreakpointType): boolean {
    return bp === 'lg' || bp === 'xl';
  }

  static isTablet(bp: BreakpointType): boolean {
    return bp === 'md' || bp === 'lg' || bp === 'xl';
  }

  static gridColumns(widthVp: number): number {
    if (widthVp >= 1200) return 5;
    if (widthVp >= 840) return 4;
    return 3;
  }

  static contentMaxWidth(widthVp: number): number {
    if (widthVp >= 1440) return 1180;
    if (widthVp >= 1000) return 960;
    return widthVp;
  }
}
