/**
 * NoteListComponent — 笔记列表组件
 * 职责：月份详情页的笔记列表，支持大卡片/小卡片模式切换、下拉刷新、滑动删除/编辑
 *
 * 使用方：MonthDetailPage
 * 初始化：由调用方通过 @Prop 传入 displayNotes、isBigCardMode、year、month 及回调函数
 */

import CommonConstants from '../../constants/CommonConstants';
import { ColorUtils } from '../../utils/ColorUtils';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { NoteItem } from '../../data/model/DataModel';

const DOMAIN = 0x0000;
const TAG = 'NoteListComponent';

/**
 * 笔记列表组件
 * 职责：月份详情页的笔记列表，支持大卡片/小卡片模式切换、下拉刷新、滑动删除/编辑
 */
@Component
export struct NoteListComponent {
  /** 要展示的笔记列表，由调用方传入 */
  @Prop displayNotes: NoteItem[] = [];
  /** 是否使用大卡片模式，由调用方控制 */
  @Prop isBigCardMode: boolean = false;
  /** 当前年份，用于展示或筛选 */
  @Prop year: number = 0;
  /** 当前月份，用于展示或筛选 */
  @Prop month: number = 0;
  /** 下拉刷新回调（由页面执行数据加载） */
  onRefresh: () => Promise<void> = async (): Promise<void> => {
  };
  /** 点击编辑按钮回调 */
  onEditNote: (note: NoteItem) => void = (note: NoteItem): void => {
  };
  /** 点击删除按钮回调 */
  onDeleteNote: (note: NoteItem) => void = (note: NoteItem): void => {
  };
  /** 点击列表项回调（页面负责更新最近查看时间并跳转详情页） */
  onNoteClick: (note: NoteItem) => void = (note: NoteItem): void => {
  };
  /** 下拉刷新中状态 */
  @State isRefreshing: boolean = false;
  private swipeNote: NoteItem = {
    id: 0,
    title: '',
    content: '',
    date: '',
    color: '',
    summary: ''
  };

  /**
   * 下拉刷新
   * 调用页面传入的 onRefresh 回调，完成后关闭刷新状态
   */
  async refreshData() {
    hilog.info(DOMAIN, TAG, 'refreshData: 开始刷新数据');
    await this.onRefresh();
    this.isRefreshing = false;
    hilog.info(DOMAIN, TAG, 'refreshData: 刷新完成, isRefreshing 设为 false');
  }

  /**
   * 获取大卡片背景色
   * 根据笔记卡片颜色计算大卡片专用背景色
   * @param cardColor 笔记卡片颜色
   * @returns 大卡片背景色
   */
  private getLargeCardColor(cardColor: string): string {
    const colorIndex = CommonConstants.PRESET_COLORS.indexOf(cardColor);
    return ColorUtils.getColorByIndexLevel(colorIndex >= 0 ? colorIndex : 0, 'large');
  }

  /**
   * 自定义刷新指示器
   * 下拉刷新时显示的加载组件
   */
  @Builder
  private refreshBuilder() {
    Row() {
      LoadingProgress().width(24).height(24)
      Text(this.isRefreshing ? '正在刷新...' : '下拉刷新').fontSize(14)
    }
  }

  /**
   * 滑动操作面板（编辑/删除）
   * 左滑显示编辑和删除按钮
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
        this.onEditNote(this.swipeNote);
      })

      Button() {
        Text('删除')
          .fontSize(14)
          .fontColor(CommonConstants.TEXT_COLOR_WHITE)
      }
      .width(56).height('100%')
      .backgroundColor(CommonConstants.DANGER_COLOR)
      .onClick(() => {
        this.onDeleteNote(this.swipeNote);
      })
    }
    .margin({ right: 8 })
    .height('100%')
    .backgroundColor(CommonConstants.SWIPE_PANEL_BG)
  }

  /**
   * 组件构建
   * 渲染笔记列表：大卡片/小卡片模式切换，支持下拉刷新和滑动操作
   */
  build() {
    Refresh({ refreshing: $$this.isRefreshing, builder: this.refreshBuilder() }) {
      if (this.isBigCardMode) {
        List({ space: 12 }) {
          ForEach(this.displayNotes, (note: NoteItem) => {
            ListItem() {
              Column() {
                Row() {
                  Text(note.date.split('-')[2])
                    .fontSize(22)
                    .fontWeight('Bold')
                    .fontColor(CommonConstants.TEXT_COLOR)

                  Text(note.title)
                    .fontSize(16)
                    .fontWeight('Medium')
                    .fontColor(CommonConstants.TEXT_COLOR)
                    .layoutWeight(1)
                    .textAlign(TextAlign.Center)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)

                Text(note.summary)
                  .fontSize(14)
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .width('100%')
                  .maxLines(5)
                  .lineHeight(22)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 10 })
              }
              .width(CommonConstants.CARD_WIDTH)
              .padding({
                left: 16,
                right: 16,
                top: 14,
                bottom: 14
              })
              .backgroundColor(this.getLargeCardColor(note.color))
              .borderRadius(12)
              .shadow(CommonConstants.SHADOW_COLOR_BG)
              .onClick(() => {
                this.onNoteClick(note);
              });
            }
            .width('100%')
          })

          ListItem() {
            Column()
              .height(5)
              .width('100%')
              .backgroundColor(Color.Transparent)
          }
        }
        .padding({ bottom: 50 })
        .width('100%')
        .height('100%')
      } else {
        List({ space: 12 }) {
          ForEach(this.displayNotes, (note: NoteItem) => {
            ListItem() {
              Column() {
                Row() {
                  Text(note.date.split('-')[2] + '日').fontSize(12).fontColor(CommonConstants.TEXT_COLOR);
                }
                .width('100%').justifyContent(FlexAlign.Start)

                Text(note.title)
                  .fontSize(16)
                  .fontWeight('Medium')
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .margin({ top: 4 })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis });
              }
              .width(CommonConstants.CARD_WIDTH)
              .height(60)
              .padding({
                left: 12,
                right: 12,
                top: 8,
                bottom: 8
              })
              .backgroundColor(note.color)
              .borderRadius(12)
              .shadow(CommonConstants.SHADOW_COLOR_BG)
              .onClick(() => {
                this.onNoteClick(note);
              });
            }
            .width('100%')
            .onTouch(() => {
              this.swipeNote = note;
            })
            .swipeAction({
              end: {
                builder: this.swipeEndBuilder,
                actionAreaDistance: 120
              }
            })
          })

          ListItem() {
            Column()
              .height(5)
              .width('100%')
              .backgroundColor(Color.Transparent)
          }
          .width('100%')
        }
        .padding({ bottom: 50 })
        .width('100%')
        .height('100%')
      }
    }
    .onRefreshing(() => {
      this.refreshData();
    })
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      hilog.info(DOMAIN, TAG, 'refresh area: width=%{public}s, height=%{public}s',
        String(newValue.width as number), String(newValue.height as number));
    })
  }
}
