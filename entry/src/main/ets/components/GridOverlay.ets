import { GridMode, PosePreset, PoseJoint } from '../common/Types';

@ComponentV2
export struct GridOverlay {
  @Param mode: GridMode = 'thirds';
  @Param panRatioX: number = -0.06;
  @Param panRatioY: number = 0;
  @Param aligned: boolean = false;
  @Param settled: boolean = false;
  @Param showGuidance: boolean = true;
  @Param showSubject: boolean = true;
  @Param pose: PosePreset | null = null;
  @Param guideColor: string = '#FFD60A';

  private readonly TARGET_X: number = 240;
  private readonly TARGET_Y: number = 190;
  private readonly BOX_W: number = 96;
  private readonly BOX_H: number = 132;

  private subjectX(): number {
    return 180 + this.panRatioX * 360;
  }

  private subjectY(): number {
    return 225 + this.panRatioY * 500;
  }

  private accent(): string {
    if (this.aligned) return '#30D158';
    if (this.settled) return 'rgba(255,255,255,0.42)';
    return this.guideColor;
  }

  private gridPath(): string {
    if (this.mode === 'thirds') {
      return 'M0 166.7 H360 M0 333.3 H360 M120 0 V500 M240 0 V500';
    }
    if (this.mode === 'diagonal') {
      return 'M0 0 L360 500 M360 0 L0 500';
    }
    if (this.mode === 'center') {
      return 'M0 250 H360 M180 0 V500';
    }
    if (this.mode === 'spiral') {
      return 'M0 500 A360 360 0 0 1 360 140 A222 222 0 0 1 138 362 A138 138 0 0 1 276 224 A84 84 0 0 1 192 308';
    }
    return '';
  }

  private gridStroke(): string {
    if (this.mode === 'spiral') return 'rgba(255,214,10,0.44)';
    return 'rgba(255,255,255,0.20)';
  }

  private skeletonPath(cx: number, cy: number, pose: PosePreset | null, solid: boolean): string {
    let joints: PoseJoint[] = [];
    if (pose != null) {
      joints = pose.joints;
    } else {
      joints = [
        { name: 'head', x: 0.5, y: 0.18 }, { name: 'neck', x: 0.5, y: 0.27 },
        { name: 'shoulderL', x: 0.42, y: 0.3 }, { name: 'shoulderR', x: 0.58, y: 0.3 },
        { name: 'elbowL', x: 0.36, y: 0.44 }, { name: 'elbowR', x: 0.64, y: 0.44 },
        { name: 'wristL', x: 0.33, y: 0.58 }, { name: 'wristR', x: 0.67, y: 0.58 },
        { name: 'hip', x: 0.5, y: 0.55 }, { name: 'kneeL', x: 0.44, y: 0.72 },
        { name: 'kneeR', x: 0.56, y: 0.72 }, { name: 'ankleL', x: 0.43, y: 0.9 },
        { name: 'ankleR', x: 0.57, y: 0.9 }
      ];
    }
    const map: Map<string, PoseJoint> = new Map<string, PoseJoint>();
    for (let i = 0; i < joints.length; i++) map.set(joints[i].name, joints[i]);
    const px = (name: string): number => {
      const j = map.get(name);
      return j == null ? cx : cx + (j.x - 0.5) * this.BOX_W * 0.9;
    };
    const py = (name: string): number => {
      const j = map.get(name);
      return j == null ? cy : cy + (j.y - 0.5) * this.BOX_H * 1.05;
    };
    const seg = (a: string, b: string): string => `M${px(a)} ${py(a)} L${px(b)} ${py(b)}`;
    const lines: string[] = [];
    lines.push(seg('head', 'neck'));
    lines.push(seg('neck', 'shoulderL'));
    lines.push(seg('neck', 'shoulderR'));
    lines.push(seg('shoulderL', 'elbowL'));
    lines.push(seg('elbowL', 'wristL'));
    lines.push(seg('shoulderR', 'elbowR'));
    lines.push(seg('elbowR', 'wristR'));
    lines.push(seg('neck', 'hip'));
    lines.push(seg('hip', 'kneeL'));
    lines.push(seg('kneeL', 'ankleL'));
    lines.push(seg('hip', 'kneeR'));
    lines.push(seg('kneeR', 'ankleR'));
    return lines.join(' ');
  }

  private targetBoxPath(): string {
    const x = this.TARGET_X - this.BOX_W / 2;
    const y = this.TARGET_Y - this.BOX_H / 2;
    return `M${x} ${y} H${x + this.BOX_W} V${y + this.BOX_H} H${x} Z`;
  }

  private subjectBoxPath(): string {
    const x = this.subjectX() - this.BOX_W / 2;
    const y = this.subjectY() - this.BOX_H / 2;
    return `M${x} ${y} H${x + this.BOX_W} V${y + this.BOX_H} H${x} Z`;
  }

  private arrowPath(): string {
    const sx = this.subjectX();
    const sy = this.subjectY();
    const tx = this.TARGET_X;
    const ty = this.TARGET_Y;
    const dx = tx - sx;
    const dy = ty - sy;
    const len = Math.sqrt(dx * dx + dy * dy);
    if (len < 30) return '';
    const ux = dx / len;
    const uy = dy / len;
    const ex = tx - ux * 58;
    const ey = ty - uy * 78;
    const ax = ex - ux * 10;
    const ay = ey - uy * 10;
    const nx = -uy;
    const ny = ux;
    return `M${sx + ux * 26} ${sy + uy * 26} L${ax} ${ay} ` +
      `M${ax + nx * 5} ${ay + ny * 5} L${ex} ${ey} L${ax - nx * 5} ${ay - ny * 5}`;
  }

  build() {
    Stack() {
      if (this.mode !== 'off' || this.showGuidance) {
        Shape() {
          if (this.mode !== 'off') {
            Path()
              .commands(this.gridPath())
              .fill(Color.Transparent)
              .stroke(this.gridStroke())
              .strokeWidth(this.mode === 'spiral' ? 1.1 : 0.75)
          }

          if (this.showGuidance) {
            if (this.mode === 'skeleton' || this.pose != null) {
              Path()
                .commands(this.skeletonPath(this.TARGET_X, this.TARGET_Y, this.pose, false))
                .fill(Color.Transparent)
                .stroke('rgba(255,214,10,0.58)')
                .strokeWidth(1.15)
                .strokeDashArray([3, 3])
            }

            if (this.aligned) {
              Path()
                .commands(this.targetBoxPath())
                .fill(Color.Transparent)
                .stroke('rgba(48,209,88,0.72)')
                .strokeWidth(1)
                .strokeLineCap(LineCapStyle.Round)
            } else {
              Path()
                .commands(this.targetBoxPath())
                .fill(Color.Transparent)
                .stroke('rgba(255,255,255,0.38)')
                .strokeWidth(1)
                .strokeDashArray([5, 5])
                .strokeLineCap(LineCapStyle.Round)
            }

            // Target crosshair
            Path()
              .commands(`M${this.TARGET_X - 5} ${this.TARGET_Y} H${this.TARGET_X + 5} M${this.TARGET_X} ${this.TARGET_Y - 5} V${this.TARGET_Y + 5}`)
              .fill(Color.Transparent)
              .stroke(this.accent())
              .strokeWidth(1)

            if (this.showSubject && !this.aligned) {
              Path()
                .commands(this.subjectBoxPath())
                .fill(Color.Transparent)
                .stroke('rgba(255,255,255,0.72)')
                .strokeWidth(1.2)
                .strokeDashArray([4, 4])

              Path()
                .commands(this.arrowPath())
                .fill(Color.Transparent)
                .stroke(this.accent())
                .strokeWidth(1.4)
                .strokeDashArray([4, 4])
                .strokeLineCap(LineCapStyle.Round)

              Circle()
                .width(7)
                .height(7)
                .fill(this.accent())
                .position({ x: this.TARGET_X - 3.5, y: this.TARGET_Y - 3.5 })
            }

            // Corner brackets, always visible while guiding
            Path()
              .commands(this.cornerPath(this.subjectX(), this.subjectY()))
              .fill(Color.Transparent)
              .stroke(this.accent())
              .strokeWidth(2)
              .strokeLineCap(LineCapStyle.Round)
          }
        }
        .width('100%')
        .height('100%')
        .viewPort({ x: 0, y: 0, width: 360, height: 500 })
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  private cornerPath(cx: number, cy: number): string {
    const x = cx - this.BOX_W / 2;
    const y = cy - this.BOX_H / 2;
    const w = this.BOX_W;
    const h = this.BOX_H;
    const l = 16;
    return `M${x} ${y + l} V${y} H${x + l} ` +
      `M${x + w - l} ${y} H${x + w} V${y + l} ` +
      `M${x + w} ${y + h - l} V${y + h} H${x + w - l} ` +
      `M${x + l} ${y + h} H${x} V${y + h - l}`;
  }
}
