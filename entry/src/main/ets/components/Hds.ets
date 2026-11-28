import { ThemeManager } from '../services/ThemeManager';

@ComponentV2
export struct NavHeaderBar {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param rightLabel: string = '';
  @Param showBack: boolean = true;
  @Param transparent: boolean = false;
  @Param onBack: () => void = () => {};
  @Param onRight: () => void = () => {};

  build() {
    Row({ space: 10 }) {
      if (this.showBack) {
        Stack() {
          Image($r('app.media.ic_chevron_left'))
            .width(18)
            .height(18)
            .fillColor($r('app.color.text_primary'))
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .backgroundColor($r('app.color.fill_subtle'))
        .onClick(() => this.onBack())
      }

      Column({ space: 1 }) {
        Text(this.title)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(11)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.rightLabel.length > 0) {
        Text(this.rightLabel)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.accent_amber'))
          .padding({ left: 8, right: 4, top: 6, bottom: 6 })
          .onClick(() => this.onRight())
      }
    }
    .width('100%')
    .height(52)
    .padding({ left: 14, right: 14 })
    .backgroundColor(this.transparent ? Color.Transparent : $r('app.color.bg_primary'))
  }
}

@ComponentV2
export struct SheetHeader {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param onClose: () => void = () => {};
  @Param showClose: boolean = true;

  build() {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(11)
            .fontColor($r('app.color.text_secondary'))
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.showClose) {
        Stack() {
          Image($r('app.media.ic_close'))
            .width(15)
            .height(15)
            .fillColor($r('app.color.text_secondary'))
        }
        .width(30)
        .height(30)
        .borderRadius(15)
        .backgroundColor($r('app.color.fill_subtle'))
        .onClick(() => this.onClose())
      }
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 4, bottom: 8 })
  }
}

@ComponentV2
export struct SectionLabel {
  @Param text: string = '';
  @Param action: string = '';
  @Param onAction: () => void = () => {};

  build() {
    Row() {
      Text(this.text)
        .fontSize(12.5)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_secondary'))
      Blank()
      if (this.action.length > 0) {
        Text(this.action)
          .fontSize(12)
          .fontColor($r('app.color.accent_amber'))
          .onClick(() => this.onAction())
      }
    }
    .width('100%')
    .padding({ left: 22, right: 22, top: 14, bottom: 6 })
  }
}

@ComponentV2
export struct CapsuleToggle {
  @Param checked: boolean = false;
  @Param interactive: boolean = true;
  @Param onChange: (next: boolean) => void = () => {};

  build() {
    Stack({ alignContent: Alignment.Start }) {
      Row()
        .width(44)
        .height(24)
        .borderRadius(12)
        .backgroundColor(this.checked ? $r('app.color.accent_amber_bright') : $r('app.color.toggle_off'))
      Row()
        .width(20)
        .height(20)
        .borderRadius(10)
        .backgroundColor(this.checked ? '#111111' : '#FFFFFF')
        .shadow({ radius: 2, color: 'rgba(0,0,0,0.22)', offsetY: 1 })
        .margin({ left: this.checked ? 22 : 2 })
        .animation({ duration: 180, curve: Curve.EaseOut })
    }
    .width(44)
    .height(24)
    .opacity(this.interactive ? 1 : 0.45)
    .onClick(() => {
      if (this.interactive) this.onChange(!this.checked);
    })
  }
}

@ComponentV2
export struct HdsRow {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param value: string = '';
  @Param icon: Resource = $r('app.media.ic_info');
  @Param showIcon: boolean = false;
  @Param danger: boolean = false;
  @Param chevron: boolean = true;
  @Param onTap: () => void = () => {};

  build() {
    Row({ space: 11 }) {
      if (this.showIcon) {
        Stack() {
          Image(this.icon)
            .width(18)
            .height(18)
            .fillColor(this.danger ? $r('app.color.danger') : $r('app.color.text_secondary'))
        }
        .width(32)
        .height(32)
        .borderRadius(9)
        .backgroundColor($r('app.color.fill_subtle'))
      }

      Column({ space: 1 }) {
        Text(this.title)
          .fontSize(15)
          .fontColor(this.danger ? $r('app.color.danger') : $r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(10.5)
            .fontColor($r('app.color.text_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.value.length > 0) {
        Text(this.value)
          .fontSize(12.5)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
      }
      if (this.chevron) {
        Image($r('app.media.ic_chevron_right'))
          .width(16)
          .height(16)
          .fillColor($r('app.color.text_tertiary'))
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 52 })
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .onClick(() => this.onTap())
  }
}

@ComponentV2
export struct ToggleRow {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param checked: boolean = false;
  @Param interactive: boolean = true;
  @Param showDivider: boolean = true;
  @Param onChange: (next: boolean) => void = () => {};

  build() {
    Column() {
      Row({ space: 10 }) {
        Column({ space: 1 }) {
          Text(this.title)
            .fontSize(15)
            .fontColor($r('app.color.text_primary'))
          if (this.subtitle.length > 0) {
            Text(this.subtitle)
              .fontSize(10.5)
              .fontColor($r('app.color.text_tertiary'))
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        CapsuleToggle({ checked: this.checked, interactive: this.interactive, onChange: (v: boolean) => this.onChange(v) })
      }
      .width('100%')
      .constraintSize({ minHeight: 52 })
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      if (this.showDivider) {
        Row()
          .width('100%')
          .height(0.5)
          .backgroundColor($r('app.color.divider'))
          .margin({ left: 16 })
      }
    }
    .width('100%')
  }
}

@ComponentV2
export struct EmptyHint {
  @Param title: string = '';
  @Param detail: string = '';
  @Param action: string = '';
  @Param onAction: () => void = () => {};

  build() {
    Column({ space: 8 }) {
      Image($r('app.media.ic_gallery'))
        .width(30)
        .height(30)
        .fillColor($r('app.color.text_tertiary'))
      Text(this.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_secondary'))
      if (this.detail.length > 0) {
        Text(this.detail)
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
          .textAlign(TextAlign.Center)
      }
      if (this.action.length > 0) {
        Text(this.action)
          .fontSize(12.5)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.accent_amber'))
          .padding({ top: 2 })
          .onClick(() => this.onAction())
      }
    }
    .width('100%')
    .padding({ top: 34, bottom: 34 })
  }
}

