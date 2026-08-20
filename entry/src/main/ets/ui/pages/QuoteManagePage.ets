/**
 * 名言管理列表页
 * 功能：展示所有名言，支持左滑编辑/删除、排序切换、新建名言
 * 用途：从首页名言卡片右上角编辑按钮跳转进入
 */

import CommonConstants from '../../constants/CommonConstants';
import { safeAreaTopValue } from '../../entryability/EntryAbility';
import { QuoteService } from '../../services/QuoteService';
import { Quote } from '../../data/model/DataModel';
import { RouterUtils } from '../../utils/RouterUtils';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { promptAction } from '@kit.ArkUI';
import { appStateManager, AppStateKeys, OperationType } from '../../utils/AppStateManager';
import { QuoteEditRouteParams } from '../../constants/RouterParams';
import { ConfirmDialog } from '../components/ConfirmDialog';

const DOMAIN = 0x0000;
const TAG = 'QuoteManagePage';

/**
 * 安全显示 Toast 提示
 * @param message 提示内容
 */
function safeShowToast(message: string): void {
  try {
    promptAction.showToast({ message, duration: 2000 });
  } catch (e) {
    hilog.error(DOMAIN, TAG, 'safeShowToast failed');
  }
}

@Entry
@Component
struct QuoteManagePage {
  @State quotes: Quote[] = [];
  @State isAscending: boolean = true;
  @State isLoading: boolean = true;
  @State isRefreshing: boolean = false;
  @State showDeleteConfirm: boolean = false;
  @State deleteTargetId: number = 0;
  @State deleteTargetContent: string = '';
  private swipeQuote: Quote = new Quote();
  private quoteService: QuoteService = QuoteService.getInstance();
  private dataChangedCallback = () => {
    this.loadData();
  };

  /**
   * 页面出现时触发
   * 加载名言数据并订阅 dataChanged 事件
   */
  aboutToAppear() {
    this.loadData();
    appStateManager.on('dataChanged', this.dataChangedCallback);
  }

  /**
   * 页面消失时触发
   * 取消订阅 dataChanged 事件，防止内存泄漏
   */
  aboutToDisappear() {
    appStateManager.off('dataChanged', this.dataChangedCallback);
  }

  /**
   * 页面显示时触发
   * 检查是否需要刷新（由 AppStore 的刷新标志控制）
   */
  onPageShow() {
    if (appStateManager.getRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED)) {
      this.loadData();
      appStateManager.clearRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED);
    }
  }

  /**
   * 加载名言数据
   * 从 QuoteService 获取所有名言，按当前排序规则排列
   */
  private async loadData() {
    this.isLoading = true;
    try {
      this.quotes = await this.quoteService.getAllQuotes(this.isAscending);
    } catch (e) {
      safeShowToast('加载名言失败');
      this.quotes = [];
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 切换排序方式
   * 在正序/倒序之间切换，并重新加载数据
   */
  private toggleSort() {
    this.isAscending = !this.isAscending;
    this.loadData();
  }

  /**
   * 编辑名言
   * @param quote 要编辑的名言对象
   */
  private handleEdit(quote: Quote) {
    const params: QuoteEditRouteParams = { mode: 'edit', quoteId: quote.id };
    RouterUtils.navigateTo<QuoteEditRouteParams>('ui/pages/QuoteEditPage', params);
  }

  /**
   * 开始删除流程
   * @param quote 要删除的名言对象
   */
  private handleDeleteStart(quote: Quote) {
    this.deleteTargetId = quote.id;
    this.deleteTargetContent = quote.content.length > 20 ? quote.content.substring(0, 16) + '...' : quote.content;
    this.showDeleteConfirm = true;
  }

  /**
   * 确认删除名言
   * 调用 QuoteService 删除，成功后刷新列表并记录操作
   */
  private async confirmDelete() {
    this.showDeleteConfirm = false;
    try {
      const ok = await this.quoteService.deleteQuote(this.deleteTargetId);
      if (ok) {
        safeShowToast('删除成功');
        appStateManager.recordOperation(OperationType.DELETE, this.deleteTargetId);
        this.loadData();
      } else {
        safeShowToast('删除失败');
      }
    } catch (e) {
      safeShowToast('删除失败');
    }
  }

  /**
   * 取消删除
   * 关闭删除确认弹窗
   */
  private cancelDelete() {
    this.showDeleteConfirm = false;
  }

  /**
   * 添加新名言
   * 跳转到名言编辑页（创建模式）
   */
  private handleAdd() {
    const params: QuoteEditRouteParams = { mode: 'create' };
    RouterUtils.navigateTo<QuoteEditRouteParams>('ui/pages/QuoteEditPage', params);
  }

  /**
   * 左滑操作面板构建器
   * 显示编辑和删除两个快捷操作按钮
   */
  @Builder
  private swipeEndBuilder() {
    Row({ space: 5 }) {
      Button() {
        SymbolGlyph($r('sys.symbol.square_and_pencil'))
          .fontSize(16)
          .fontColor([CommonConstants.TEXT_COLOR_WHITE])
      }
      .width(56).height('100%')
      .backgroundColor(CommonConstants.THEME_COLOR)
      .onClick(() => {
        this.handleEdit(this.swipeQuote);
      })

      Button() {
        Text('删除')
          .fontSize(14)
          .fontColor(CommonConstants.TEXT_COLOR_WHITE)
      }
      .width(56).height('100%')
      .backgroundColor(CommonConstants.DANGER_COLOR)
      .onClick(() => {
        this.handleDeleteStart(this.swipeQuote);
      })
    }
    .margin({ right: 8 })
    .height('100%')
    .backgroundColor(CommonConstants.SWIPE_PANEL_BG)
  }

  /**
   * 自定义刷新指示器
   * 功能：下拉刷新时显示的自定义刷新组件
   */
  @Builder
  private refreshBuilder() {
    Row() {
      LoadingProgress()
        .width(24)
        .height(24)
      Text(this.isRefreshing ? '正在刷新...' : '下拉刷新')
        .fontSize(14)
    }
  }

  /**
   * 下拉刷新回调
   * 功能：直接刷新名言数据，不切换 loading 状态以保持动画连贯
   */
  private async onRefresh() {
    try {
      this.quotes = await this.quoteService.getAllQuotes(this.isAscending);
    } catch (e) {
      safeShowToast('刷新失败');
      this.quotes = [];
    } finally {
      this.isRefreshing = false;
    }
  }

  /**
   * 页面构建
   * 渲染页面 UI，根据状态展示：加载中 / 空状态 / 名言列表
   * 包含：顶部导航栏、排序切换、左滑操作、删除确认弹窗、悬浮新建按钮
   */
  build() {
    Stack() {
      Column() {
        Row() {
          Row() {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(22)
              .fontColor([CommonConstants.TEXT_COLOR_WHITE])
              .fontWeight(FontWeight.Bold)
          }
          .width(36)
          .height(36)
          .backgroundColor('rgba(255, 255, 255, 0.2)')
          .borderRadius(18)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })

          Text('名言管理')
            .fontSize(22)
            .fontWeight('Bold')
            .fontColor(CommonConstants.TEXT_COLOR_WHITE)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)

          Row() {
            SymbolGlyph(this.isAscending ? $r('sys.symbol.arrow_up') : $r('sys.symbol.arrow_down'))
              .fontSize(18)
              .fontColor([CommonConstants.TEXT_COLOR_WHITE])
              .fontWeight(FontWeight.Bold)
          }
          .width(36)
          .height(36)
          .backgroundColor('rgba(255, 255, 255, 0.2)')
          .borderRadius(18)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.toggleSort();
          })
        }
        .width('100%')
        .padding({
          left: 16,
          right: 16,
          top: 5,
          bottom: 5
        })
        .backgroundColor(CommonConstants.THEME_COLOR)
        .alignItems(VerticalAlign.Center)

        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40)
            Text('加载中...').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 8 })
          }
          .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else if (this.quotes.length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.doc')).fontSize(80).margin({ bottom: 16 })
            Text('暂无名言')
              .fontSize(18)
              .fontWeight('Medium')
              .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
              .margin({ bottom: 8 })
            Text('点击右下角按钮添加名言')
              .fontSize(14)
              .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
              .margin({ bottom: 24 })
          }
          .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else {
          Refresh({ refreshing: $$this.isRefreshing, builder: this.refreshBuilder() }) {
            List({ space: 10 }) {
              ForEach(this.quotes, (quote: Quote, index: number) => {
                ListItem() {
                  Column() {
                    Text(quote.content)
                      .fontSize(16)
                      .fontColor(CommonConstants.TEXT_COLOR)
                      .width('100%')
                      .maxLines(5)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    if (quote.author.length > 0) {
                      Text(`—— ${quote.author}`)
                        .fontSize(14)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                        .width('100%')
                        .textAlign(TextAlign.End)
                        .margin({ top: 6, right: 6 })
                    }
                  }
                  .padding(10)
                  .width('90%')
                  .align(Alignment.Center)
                  .backgroundColor(CommonConstants.PRESET_COLORS[index % CommonConstants.PRESET_COLORS.length])
                  .borderRadius(12)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                }
                .width('100%')
                .onTouch(() => {
                  this.swipeQuote = quote;
                })
                .swipeAction({
                  end: {
                    builder: this.swipeEndBuilder,
                    actionAreaDistance: 120
                  }
                })
              }, (quote: Quote) => quote.id.toString())

              ListItem() {
                Column()
                  .height(5)
                  .width('100%')
                  .backgroundColor(Color.Transparent)
              }
            }
            .width('100%').height('100%')
            .padding({ top: 8, bottom: 75 })
            .scrollBar(BarState.On)
          }
          .onRefreshing(() => {
            this.onRefresh();
          })
        }
      }
      .width('100%').height('100%')

      // 右下角悬浮新建按钮
      Button() {
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize(24)
          .fontColor([CommonConstants.TEXT_COLOR_WHITE])
          .fontWeight(FontWeight.Bold)
      }
      .width(50)
      .height(50)
      .backgroundColor(CommonConstants.THEME_COLOR)
      .borderRadius(28)
      .position({
        right: 24,
        bottom: 90
      })
      .shadow(CommonConstants.SHADOW_COLOR_BG)
      .zIndex(1)
      .onClick(() => {
        this.handleAdd();
      })

      if (this.showDeleteConfirm) {
        ConfirmDialog({
          visible: this.showDeleteConfirm,
          title: '确认删除',
          message: `确定要删除这条名言吗？\n"${this.deleteTargetContent}"\n删除后将无法恢复！`,
          confirmText: '删除',
          onCancel: () => {
            this.cancelDelete();
          },
          onConfirm: () => {
            this.confirmDelete();
          }
        })
      }
    }
    .padding({ top: safeAreaTopValue })
    .width('100%').height('100%').backgroundColor(CommonConstants.BACKGROUND_COLOR)
  }
}
