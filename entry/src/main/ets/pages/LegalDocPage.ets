import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../common/Constants';
import { NavHeaderBar } from '../components/Hds';
import { ThemeManager } from '../services/ThemeManager';

interface LegalParams {
  docType: string;
}

interface DocLine {
  text: string;
  level: number;
}

@Entry
@ComponentV2
struct LegalDocPage {
  @Local title: string = '隐私政策';
  @Local lines: DocLine[] = [];
  @Local failed: boolean = false;

  aboutToAppear(): void {
    ThemeManager.applyPageChrome();
    const params = this.getUIContext().getRouter().getParams() as LegalParams;
    const key = params != null && params.docType != null ? params.docType : 'privacy';
    this.load(key);
  }

  onPageShow(): void {
    ThemeManager.applyPageChrome();
  }

  private load(key: string): void {
    let file = 'legal/privacy.md';
    for (let i = 0; i < AppConstants.LEGAL_DOCS.length; i++) {
      if (AppConstants.LEGAL_DOCS[i].key === key) {
        this.title = AppConstants.LEGAL_DOCS[i].title;
        file = AppConstants.LEGAL_DOCS[i].file;
      }
    }
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const raw = ctx.resourceManager.getRawFileContentSync(file);
      const decoder = util.TextDecoder.create('utf-8');
      const text = decoder.decodeToString(raw);
      this.lines = LegalDocPage.parse(text);
      this.failed = this.lines.length === 0;
    } catch (e) {
      hilog.warn(0x0001, 'ProCamLegal', 'load failed: %{public}s', JSON.stringify(e));
      this.failed = true;
    }
  }

  private static parse(text: string): DocLine[] {
    const out: DocLine[] = [];
    const rows = text.replace(/\r\n/g, '\n').split('\n');
    for (let i = 0; i < rows.length; i++) {
      let line = rows[i].trim();
      if (line.length === 0) continue;
      let level = 0;
      while (line.startsWith('#')) {
        level += 1;
        line = line.substring(1).trim();
      }
      if (line.startsWith('- ')) {
        line = '· ' + line.substring(2).trim();
        level = 3;
      }
      if (line.startsWith('> ')) {
        line = line.substring(2).trim();
        level = 4;
      }
      out.push({ text: line, level: level });
    }
    return out;
  }

  private fontSize(level: number): number {
    if (level === 0) return 12.5;
    if (level === 1) return 20;
    if (level === 2) return 15;
    return 12.5;
  }

  private fontWeight(level: number): FontWeight {
    return level === 1 || level === 2 ? FontWeight.Bold : FontWeight.Normal;
  }

  private textColor(level: number): ResourceColor {
    return level === 1 || level === 2 ? $r('app.color.text_primary') : $r('app.color.text_secondary');
  }

  build() {
    Column() {
      NavHeaderBar({
        title: this.title,
        subtitle: `更新日期 2026-11-28 · ${AppConstants.VERSION_NAME}`,
        onBack: () => this.getUIContext().getRouter().back()
      })

      if (this.failed) {
        Column({ space: 8 }) {
          Text('文档加载失败').fontSize(14).fontColor($r('app.color.text_secondary'))
          Text('请检查安装包完整性后重试').fontSize(11).fontColor($r('app.color.text_tertiary'))
        }
        .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 8 }) {
            ForEach(this.lines, (line: DocLine, idx: number) => {
              Text(line.text)
                .fontSize(this.fontSize(line.level))
                .fontWeight(this.fontWeight(line.level))
                .fontColor(this.textColor(line.level))
                .lineHeight(line.level === 0 ? 21 : line.level === 1 ? 28 : 22)
                .width('100%')
                .padding({
                  top: line.level === 1 ? 18 : line.level === 2 ? 12 : 2,
                  bottom: line.level === 1 ? 4 : 0
                })
            }, (line: DocLine, idx: number) => `${idx}`)

            Text(`Version ${AppConstants.VERSION_NAME} (${AppConstants.VERSION_CODE}) · ${AppConstants.ICP}`)
              .fontSize(10)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding({ top: 30, bottom: 30 })
          }
          .width('100%')
          .constraintSize({ maxWidth: 760 })
          .padding({ left: 20, right: 20, top: 4 })
        }
      .align(Alignment.Top)
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_primary'))
  }
}
