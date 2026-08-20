/**
 * ShareImageCardComponent — 分享图片卡片组件
 * 职责：将笔记内容渲染为可分享的图片卡片
 *
 * 使用方：DetailPage 笔记详情页
 * 初始化：由调用方通过 @Prop 传入笔记内容和卡片样式
 */

import CommonConstants from '../../constants/CommonConstants';

/**
 * 判断背景色是否为深色
 * 根据颜色亮度计算，用于自动适配文字颜色
 * @param hexColor 十六进制颜色值
 * @returns true 表示深色背景
 */
function isDarkBackground(hexColor: string): boolean {
  const color = hexColor.replace('#', '');
  const r = parseInt(color.substring(0, 2), 16);
  const g = parseInt(color.substring(2, 4), 16);
  const b = parseInt(color.substring(4, 6), 16);
  const luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  return luminance < 0.5;
}

/**
 * 分享图片卡片组件
 * 职责：将笔记内容渲染为可分享的图片卡片
 */
@Component
export struct ShareImageCardComponent {
  /** 笔记标题 */
  @Prop title: string = ''
  /** 笔记简介 */
  @Prop summary: string = ''
  /** 笔记正文 */
  @Prop content: string = ''
  /** 创建时间文本 */
  @Prop createTimeText: string = ''
  /** 更新时间文本 */
  @Prop updateTimeText: string = ''
  /** 卡片背景色 */
  @Prop cardColor: string = CommonConstants.TEXT_COLOR_WHITE
  /** 是否显示简介 */
  @Prop showSummary: boolean = true
  /** 是否显示时间 */
  @Prop showTime: boolean = false
  /** 正文最大行数 */
  @Prop maxLines: number = 100

  /**
   * 主文字颜色
   * 根据卡片背景色自动选择白色或深色文字
   */
  private get primaryColor(): string {
    let darkBg = isDarkBackground(this.cardColor);
    return darkBg ? CommonConstants.TEXT_COLOR_WHITE : CommonConstants.TEXT_COLOR;
  }

  /**
   * 次要文字颜色
   * 根据卡片背景色自动选择半透明白色或次要深色文字
   */
  private get secondaryColor(): string {
    let darkBg = isDarkBackground(this.cardColor);
    return darkBg ? 'rgba(255,255,255,0.65)' : CommonConstants.TEXT_COLOR_SECONDARY;
  }

  /**
   * 品牌文字颜色
   * 用于底部"来自 MindGlow Diary"文字
   */
  private get brandColor(): string {
    let darkBg = isDarkBackground(this.cardColor);
    return darkBg ? 'rgba(255,255,255,0.4)' : '#AAAAAA';
  }

  /**
   * 分割线颜色
   * 根据卡片背景色自动选择分割线颜色
   */
  private get dividerColor(): string {
    let darkBg = isDarkBackground(this.cardColor);
    return darkBg ? 'rgba(255,255,255,0.25)' : 'rgba(0,0,0,0.2)';
  }

  /**
   * 组件构建
   * 渲染 1080x1920 的分享图片卡片：标题、简介、正文、时间、品牌标识
   */
  build() {
    Column() {
      Column()
        .width('100%')
        .height(48)

      Text(this.title)
        .fontSize(72)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.primaryColor)
        .width('100%')
        .padding({ left: 48, right: 48 })
        .lineHeight(86)

      Column()
        .width('100%')
        .height(this.showSummary ? 24 : 20)

      if (this.showSummary) {
        Text('简介')
          .fontSize(52)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.secondaryColor)
          .width('100%')
          .padding({ left: 48, right: 48 })
          .textAlign(TextAlign.Center)

        Column()
          .width('100%')
          .height(8)

        Text(this.summary)
          .fontSize(48)
          .fontColor(this.secondaryColor)
          .width('100%')
          .padding({ left: 48, right: 48 })
          .lineHeight(64)

        Column()
          .width('100%')
          .height(16)

        Row() {
          Divider()
            .strokeWidth(2)
            .color(this.dividerColor)
        }
        .width('100%')
        .padding({ left: 48, right: 48 })

        Column()
          .width('100%')
          .height(16)

        Text('正文')
          .fontSize(52)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.secondaryColor)
          .width('100%')
          .padding({ left: 48, right: 48 })
          .textAlign(TextAlign.Center)

        Column()
          .width('100%')
          .height(8)
      }

      Text(this.content)
        .fontSize(48)
        .fontColor(this.primaryColor)
        .width('100%')
        .padding({ left: 48, right: 48 })
        .lineHeight(64)
        .maxLines(this.maxLines)

      Blank()
        .layoutWeight(1)

      if (this.showTime) {
        Column() {
          Text(`创建于 ${this.createTimeText}`)
            .fontSize(33)
            .fontColor(this.secondaryColor)
          Text(`编辑于 ${this.updateTimeText}`)
            .fontSize(33)
            .fontColor(this.secondaryColor)
            .margin({ top: 8 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.End)
        .padding({ right: 48 })
        .margin({ bottom: 32 })
      }

      Row() {
        Blank()
        Text('来自 MindGlow Diary')
          .fontSize(20)
          .fontColor(this.brandColor)
      }
      .width('100%')
      .padding({ right: 48, bottom: 48 })
    }
    .width(1080)
    .height(1920)
    .backgroundColor(this.cardColor)
    .clip(true)
  }
}
