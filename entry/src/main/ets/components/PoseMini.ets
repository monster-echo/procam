import { PoseJoint, PosePreset } from '../common/Types';

@ComponentV2
export struct PoseMini {
  @Require @Param pose: PosePreset;
  @Param color: string = '#FFD60A';
  @Param widthVp: number = 70;
  @Param heightVp: number = 96;

  private path(): string {
    const map: Map<string, PoseJoint> = new Map<string, PoseJoint>();
    for (let i = 0; i < this.pose.joints.length; i++) map.set(this.pose.joints[i].name, this.pose.joints[i]);
    const px = (name: string): number => {
      const j = map.get(name);
      return j == null ? 50 : 50 + (j.x - 0.5) * 78;
    };
    const py = (name: string): number => {
      const j = map.get(name);
      return j == null ? 70 : 8 + j.y * 120;
    };
    const seg = (a: string, b: string): string => `M${px(a)} ${py(a)} L${px(b)} ${py(b)}`;
    const list: string[] = [];
    list.push(seg('head', 'neck'));
    list.push(seg('neck', 'shoulderL'));
    list.push(seg('neck', 'shoulderR'));
    list.push(seg('shoulderL', 'elbowL'));
    list.push(seg('elbowL', 'wristL'));
    list.push(seg('shoulderR', 'elbowR'));
    list.push(seg('elbowR', 'wristR'));
    list.push(seg('neck', 'hip'));
    list.push(seg('hip', 'kneeL'));
    list.push(seg('kneeL', 'ankleL'));
    list.push(seg('hip', 'kneeR'));
    list.push(seg('kneeR', 'ankleR'));
    return list.join(' ');
  }

  private headX(): number {
    for (let i = 0; i < this.pose.joints.length; i++) {
      if (this.pose.joints[i].name === 'head') return 50 + (this.pose.joints[i].x - 0.5) * 78;
    }
    return 50;
  }

  private headY(): number {
    for (let i = 0; i < this.pose.joints.length; i++) {
      if (this.pose.joints[i].name === 'head') return 8 + this.pose.joints[i].y * 120;
    }
    return 30;
  }

  build() {
    Stack() {
      Shape() {
        Path()
          .commands(this.path())
          .fill(Color.Transparent)
          .stroke(this.color)
          .strokeWidth(2.2)
          .strokeLineCap(LineCapStyle.Round)
        Circle()
          .width(13)
          .height(13)
          .fill(Color.Transparent)
          .stroke(this.color)
          .strokeWidth(2.2)
          .position({ x: this.headX() - 6.5, y: this.headY() - 6.5 })
      }
      .width('100%')
      .height('100%')
      .viewPort({ x: 0, y: 0, width: 100, height: 140 })
    }
    .width(this.widthVp)
    .height(this.heightVp)
  }
}
