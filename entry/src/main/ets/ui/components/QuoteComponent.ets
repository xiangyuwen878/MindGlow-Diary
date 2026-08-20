/**
 * QuoteComponent — 名言组件
 * 职责：展示名言并提供刷新、编辑和新建功能
 *
 * 使用方：HomePage 首页名言区域
 * 初始化：由调用方传入 currentQuote 和回调函数
 */

// ==================== 模块导入区域 ====================

import CommonConstants from '../../constants/CommonConstants';
import { Quote } from '../../data/model/DataModel';

// ==================== 组件定义区域 ====================

@Component
export struct QuoteComponent {
  /** 当前展示的名言数据，由调用方传入 */
  @Prop currentQuote: Quote = new Quote(0, '加载中...', '');
  /** 刷新名言回调，点击刷新按钮时触发 */
  refreshQuoteCallback: () => void = () => {
  };
  /** 编辑名言回调，点击编辑按钮时触发 */
  onEditCallback: () => void = () => {
  };

  /**
   * 构造方法
   * @param refreshQuoteCallback 刷新名言回调
   * @param onEditCallback 编辑名言回调
   */
  constructor(refreshQuoteCallback: () => void, onEditCallback: () => void = () => {
  }) {
    super();
    this.refreshQuoteCallback = refreshQuoteCallback;
    this.onEditCallback = onEditCallback;
  }

  /**
   * 构建组件UI
   * 功能：渲染名言展示界面
   */
  build() {
    Column() {
      // 标题
      Text('今日名言')
        .fontSize(18)
        .fontWeight('Medium')
        .fontColor(CommonConstants.TEXT_COLOR)
        .margin({ bottom: 12, top: 6 });

      // 名言卡片区域
      Stack() {
        Column() {
          // 名言内容
          Text(`"${this.currentQuote.content}"`)
            .fontSize(16)
            .fontColor(CommonConstants.TEXT_COLOR)
            .textAlign(TextAlign.Center)
            .width('100%');

          // 作者
          if (this.currentQuote.author.length > 0) {
            Text(`—— ${this.currentQuote.author}`)
              .fontSize(14)
              .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
              .textAlign(TextAlign.End)
              .width('100%')
              .margin({ top: 8 });
          }
        }
        .height(120)
        .width('100%')
        .padding(16)
        .backgroundColor(CommonConstants.QUOTE_CARD_BG)
        .borderRadius(15)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .shadow(CommonConstants.SHADOW_LIGHT_BG);

        // 右上角编辑按钮
        Button() {
          SymbolGlyph($r('sys.symbol.square_and_pencil'))
            .fontSize(12)
            .fontColor([CommonConstants.THEME_COLOR]);
        }
        .width(24)
        .height(24)
        .backgroundColor('transparent')
        .borderRadius(12)
        .position({
          right: 8,
          top: 8
        })
        .onClick(() => {
          this.onEditCallback();
        });

        // 刷新按钮
        Button() {
          SymbolGlyph($r('sys.symbol.arrow_clockwise'))
            .fontSize(14)
            .fontColor([CommonConstants.THEME_COLOR]);
        }
        .width(24)
        .height(24)
        .backgroundColor('transparent')
        .borderRadius(12)
        .position({
          right: 8,
          bottom: 8
        })
        .onClick(() => {
          this.refreshQuoteCallback();
        });
      }
      .width('100%');
    }
  }
}
