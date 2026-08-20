/**
 * SearchComponent — 搜索组件（顶部搜索栏）
 * 职责：提供搜索输入框、清除按钮、搜索中加载指示
 *
 * 使用方：HomePage 首页搜索栏
 * 初始化：由调用方通过 @Prop 传入 searchText 和 isSearching，通过回调接收用户操作
 */

import CommonConstants from '../../constants/CommonConstants';

/**
 * 搜索组件（顶部搜索栏）
 * 职责：提供搜索输入框、清除按钮、搜索中加载指示
 */
@Component
export struct SearchComponent {
  /** 当前搜索关键词，由调用方控制 */
  @Prop searchText: string = '';
  /** 搜索中加载状态，控制 LoadingProgress 显示 */
  @Prop isSearching: boolean = false;
  /** 输入内容变化回调，实时上报给调用方 */
  onTextChange: (value: string) => void = () => {
  };
  /** 清除搜索回调，点击清除按钮时触发 */
  onClearSearch: () => void = () => {
  };

  /**
   * 组件构建
   * 渲染顶部搜索栏：搜索图标、输入框、清除按钮、搜索中加载指示
   */
  build() {
    Column() {
      Row() {
        Row() {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(20)
            .margin({ left: 10 });
          TextInput({ text: this.searchText, placeholder: '搜索笔记...' })
            .layoutWeight(1)
            .height('100%')
            .fontSize(16)
            .backgroundColor('transparent')
            .onChange((value: string) => {
              this.onTextChange(value);
            });
          if (this.searchText.length > 0) {
            if (this.isSearching) {
              LoadingProgress().width(16).height(16).margin({ left: 8 });
            }
            Row() {
              SymbolGlyph($r('sys.symbol.xmark'))
                .margin({ right: 10 })
                .fontSize(16)
            }
            .width(24)
            .height(24)
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            .margin({ left: 8 })
            .onClick(() => {
              this.onClearSearch();
            });
          }
        }
        .width(CommonConstants.SEARCH_INPUT_WIDTH)
        .height(36)
        .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
        .borderRadius(30)
      }
      .width('100%')
      .padding({
        top: 5,
        left: 5,
        right: 5,
        bottom: 8
      })
      .backgroundColor(CommonConstants.THEME_COLOR)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
  }
}
