/**
 * SearchResultsView — 搜索结果页组件
 * 职责：展示搜索结果 / 搜索历史 / 未找到状态 / 暂无搜索历史
 * 说明：展示状态与回调由 HomePage 通过结构化参数（@Prop + 回调）传入，
 *       本组件不持有任何搜索逻辑，仅负责渲染
 * 布局：搜索历史页的标题栏（退出搜索/搜索历史/全部清除）固定在顶部，
 *       下方的历史列表 / 内容区独立滚动
 *
 * 使用方：HomePage 搜索结果区域
 * 初始化：由调用方通过 @Prop 传入搜索状态和回调函数
 */

import CommonConstants from '../../constants/CommonConstants';
import { Memo } from '../../data/model/DataModel';
import { DateUtils } from '../../utils/DateUtils';
import { RouterUtils } from '../../utils/RouterUtils';
import { DetailRouteParams } from '../../constants/RouterParams';

/**
 * 搜索结果页组件
 * 职责：展示搜索结果 / 搜索历史 / 未找到状态 / 暂无搜索历史
 */
@Component
export struct SearchResultsView {
  /** 当前搜索关键词，由调用方控制 */
  @Prop searchText: string = '';
  /** 搜索结果列表，由调用方根据搜索状态更新 */
  @Prop searchResults: Memo[] = [];
  /** 搜索中加载状态，控制 LoadingProgress 显示 */
  @Prop isSearching: boolean = false;
  /** 搜索历史关键词列表，由调用方持久化管理 */
  @Prop searchHistory: string[] = [];
  /** 退出搜索回调，点击"退出搜索"时触发 */
  onExitSearch: () => void = () => {
  };
  /** 清除全部历史回调，点击"全部清除"时触发 */
  onClearHistory: () => void = () => {
  };
  /** 删除单个历史项回调，点击历史项删除图标时触发 */
  onDeleteHistoryItem: (keyword: string) => void = () => {
  };
  /** 选择历史关键词回调，点击历史项主体时触发 */
  onSelectHistory: (keyword: string) => void = () => {
  };

  /**
   * 组件构建
   * 渲染搜索结果/搜索历史/空状态，根据搜索状态切换展示内容
   */
  build() {
    Column() {
      // ==================== 固定头部：搜索历史页专用 ====================
      if (!this.isSearching && this.searchResults.length === 0 && this.searchText.length === 0) {
        Row() {
          // 左侧：返回按钮 + 退出搜索
          Row() {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(18)
              .fontColor([CommonConstants.TEXT_COLOR])
              .margin({ left: 15 })
            Text('退出搜索')
              .fontSize(14)
              .fontColor(CommonConstants.TEXT_COLOR)
              .margin({ left: 4 })
          }
          .onClick(() => {
            this.onExitSearch();
          })

          // 中间：搜索历史标题（居中）
          Text('搜索历史')
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor(CommonConstants.TEXT_COLOR)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          // 右侧：全部清除（始终显示）
          Text('全部清除')
            .fontSize(14)
            .fontColor(CommonConstants.THEME_COLOR)
            .clickEffect({ level: ClickEffectLevel.LIGHT })
            .onClick(() => {
              this.onClearHistory();
            })
            .margin({ right: 15 })
        }
        .width('100%')
        // 顶部留大空白（与搜索框分隔），底部不设间距使历史列表紧贴标题栏
        .padding({
          left: 4,
          right: 4,
          top: 50,
          bottom: 12
        })
      }

      // ==================== 可滚动内容区 ====================
      Scroll() {
        Column({ space: 12 }) {
          if (this.isSearching) {
            // 搜索中
            Column() {
              LoadingProgress().width(32).height(32)
              Text('搜索中...').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 8 })
            }
            .width('100%')
            .padding({ top: 48 })
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          } else if (this.searchResults.length > 0) {
            // 搜索结果
            Column({ space: 12 }) {
              ForEach(this.searchResults, (memo: Memo) => {
                Row() {
                  Column() {
                    Text(memo.title)
                      .fontSize(16)
                      .fontWeight('Medium')
                      .fontColor(CommonConstants.TEXT_COLOR);
                    Text(DateUtils.formatToDisplay(memo.recordDate))
                      .fontSize(14)
                      .fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
                  }
                  .width('100%')
                  .backgroundColor(memo.cardColor)
                  .borderRadius(12)
                  .padding(8)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                  .onClick(() => {
                    RouterUtils.navigateTo<DetailRouteParams>('ui/pages/DetailPage', { id: memo.id });
                  });
                }
                .width('90%')
                .alignSelf(ItemAlign.Center)
              }, (memo: Memo) => memo.id.toString())

              Column()
                .height(50)
                .width('100%')
                .backgroundColor(Color.Transparent)
            }
            .width('100%')
            .padding({ top: 16 })
          } else if (this.searchText.length > 0) {
            // 未找到
            Column() {
              SymbolGlyph($r('sys.symbol.doc')).fontSize(80).fontColor([CommonConstants.TEXT_COLOR_SECONDARY]);
              Text('未找到相关笔记').fontSize(16).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 12 });
              Text('换个关键词试试').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 4 });
            }
            .height('100%')
            .width('100%')
            .padding({ bottom: 48 })
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          } else if (this.searchHistory.length > 0) {
            // 搜索历史列表（标题栏已固定在顶部）
            Column({ space: 10 }) {
              ForEach(this.searchHistory, (keyword: string) => {
                Row() {
                  // 历史图标
                  SymbolGlyph($r('sys.symbol.clock'))
                    .fontSize(18)
                    .margin({ right: 12 })
                    .fontColor([CommonConstants.TEXT_COLOR_SECONDARY])

                  // 历史关键词
                  Text(keyword)
                    .fontSize(14)
                    .fontColor(CommonConstants.TEXT_COLOR)
                    .flexGrow(1)
                    .margin({ right: 8 })

                  // 删除图标
                  SymbolGlyph($r('sys.symbol.trash'))
                    .fontSize(20)
                    .fontColor([CommonConstants.TEXT_COLOR_TERTIARY])
                    .padding(8)
                    .backgroundColor(Color.Transparent)
                    .borderRadius(8)
                    .stateStyles({
                      pressed: {
                        .backgroundColor('rgba(0,0,0,0.05)')
                      }
                    })
                    .onClick(() => {
                      this.onDeleteHistoryItem(keyword);
                    });
                }
                .width('100%')
                .padding({
                  left: 25,
                  right: 16,
                  top: 8,
                  bottom: 8
                })
                .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
                .borderRadius(14)
                .shadow({ color: 'rgba(0,0,0,0.04)', radius: 8, offsetY: 2 })
                .onClick(() => {
                  this.onSelectHistory(keyword);
                });
              }, (keyword: string) => keyword)
            }
            .padding({ left: 12, right: 12 })
          } else {
            // 暂无搜索历史（清空后空状态）
            Column() {
              SymbolGlyph($r('sys.symbol.folder')).fontSize(80).fontColor([CommonConstants.TEXT_COLOR_SECONDARY]);
              Text('暂无搜索历史').fontSize(16).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 12 });
              Text('搜索过的关键词会显示在这里')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                .margin({ top: 4 });
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .padding({ bottom: 30 })
          }
        }
        .width('100%')
        // 底部留空给底部导航；顶部不加间距，保证历史列表紧贴固定标题栏
        .padding({ bottom: 30 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
      // Scroll 有高度限制时，内容不足一屏会默认垂直居中，这里强制从顶部排布
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
  }
}
