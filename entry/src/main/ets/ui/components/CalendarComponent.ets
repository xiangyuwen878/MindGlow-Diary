/**
 * CalendarComponent — 学习日历热力图组件
 * 职责：以日历热力图形式展示每日笔记创建数量，支持左右滑动切换月份、点击查看详情
 *
 * 使用方：HomePage 学习数据可视化区域
 * 初始化：由调用方通过 @Prop 传入 availableMonths 和当前年月
 */

import CommonConstants from '../../constants/CommonConstants';
import { MonthData } from '../../data/model/DataModel';
import { MemoService } from '../../services/MemoService';
import {
  CalendarCellData,
  buildCellDataForMonth,
  getRowCount,
  generateRowIndices,
  getMonthIndex
} from '../../utils/CalendarUtils';

const WEEKDAY_LABELS: string[] = ['日', '一', '二', '三', '四', '五', '六'];
const WEEK_COLS: number[] = [0, 1, 2, 3, 4, 5, 6];

/**
 * 学习日历热力图组件
 * 职责：以日历热力图形式展示每日笔记创建数量，支持左右滑动切换月份、点击查看详情
 */
@Component
export struct CalendarComponent {
  /** 可浏览的月份列表，由调用方传入 */
  @Prop availableMonths: MonthData[] = [];
  /** 当前年份，由调用方控制，变化时同步更新显示月份 */
  @Prop @Watch('onPropChanged') currentYear: number = 0;
  /** 当前月份，由调用方控制，变化时同步更新显示月份 */
  @Prop @Watch('onPropChanged') currentMonth: number = 0;
  /** 日历刷新键，变化时重新加载当前月份数据 */
  @Prop @Watch('onCalendarRefreshKeyChanged') calendarRefreshKey: number = 0;
  /** 当前月份每日笔记创建数量映射 */
  @State dayCounts: Map<number, number> = new Map();
  /** 日期气泡提示显示状态 */
  @State tooltipVisible: boolean = false;
  /** 日期气泡提示文本 */
  @State tooltipText: string = '';
  /** 当前月份日历单元格数据 */
  @State @Watch('onCellDataChanged') cellData: CalendarCellData[] = [];
  /** 当前显示年份 */
  @State @Watch('onDisplayMonthChanged') displayYear: number = 0;
  /** 当前显示月份 */
  @State @Watch('onDisplayMonthChanged') displayMonth: number = 0;
  /** 滑动偏移量，用于滑动动画 */
  @State @Watch('onSwipeStateChanged') swipeOffsetX: number = 0;
  /** 是否正在滑动中 */
  @State @Watch('onSwipeStateChanged') isSwiping: boolean = false;
  /** 过渡月份单元格数据，滑动时显示 */
  @State @Watch('onTransitionDataChanged') transitionCellData: CalendarCellData[] = [];
  /** 过渡年份 */
  @State transitionYear: number = 0;
  /** 过渡月份 */
  @State transitionMonth: number = 0;
  /** 滑动方向：-1 为上个月，1 为下个月 */
  @State transitionDirection: number = 0;
  /** 容器宽度，用于计算滑动阈值 */
  @State containerWidth: number = 0;
  /** MemoService 单例，用于获取月度统计数据 */
  private memoService: MemoService = MemoService.getInstance();
  /** 气泡提示自动隐藏定时器 */
  private tooltipTimer: number = -1;
  /** 过渡动画锁，防止动画期间重复触发 */
  private isTransitionLocked: boolean = false;

  /**
   * 组件出现时触发
   * 初始化显示月份，加载当前月份数据
   */
  aboutToAppear() {
    this.displayYear = this.currentYear;
    this.displayMonth = this.currentMonth;
    console.info(
      `[Calendar] aboutToAppear: currentYear=${this.currentYear}, currentMonth=${this.currentMonth}, displayYear=${this.displayYear}, displayMonth=${this.displayMonth}`);
    this.loadCurrentMonth();
  }

  /**
   * 监听 cellData 状态变化
   * 记录日历单元格数据变化，用于调试
   */
  private onCellDataChanged() {
    const nonEmpty = this.cellData.filter(c => !c.isPlaceholder && c.count > 0).map(c => `${c.day}:${c.count}`);
    console.info(
      `[Calendar] @Watch cellData changed: length=${this.cellData.length}, nonEmptyDays=[${nonEmpty.join(',')}]`);
  }

  /**
   * 监听显示月份变化
   * 记录月份切换时机，用于调试滑动动画
   */
  private onDisplayMonthChanged() {
    console.info(
      `[Calendar] @Watch displayMonth changed: displayYear=${this.displayYear}, displayMonth=${this.displayMonth}`);
  }

  /**
   * 监听滑动状态变化
   * 记录滑动偏移和状态，用于调试手势动画
   */
  private onSwipeStateChanged() {
    console.info(`[Calendar] @Watch swipeState: isSwiping=${this.isSwiping}, swipeOffsetX=${this.swipeOffsetX}`);
  }

  /**
   * 监听过渡月份数据变化
   * 记录滑动过渡时的单元格数据变化
   */
  private onTransitionDataChanged() {
    const nonEmpty =
      this.transitionCellData.filter(c => !c.isPlaceholder && c.count > 0).map(c => `${c.day}:${c.count}`);
    console.info(
      `[Calendar] @Watch transitionData changed: length=${this.transitionCellData.length}, nonEmptyDays=[${nonEmpty.join(
        ',')}]`);
  }

  /**
   * 监听外部传入的 currentYear/currentMonth 变化
   * 父组件更新月份时，同步更新显示月份并重新加载数据
   */
  private onPropChanged() {
    console.info(
      `[Calendar] onPropChanged: currentYear=${this.currentYear}, currentMonth=${this.currentMonth}, displayYear=${this.displayYear}, displayMonth=${this.displayMonth}`);
    // 父组件更新了当前月份，重置显示月份并重新加载数据
    this.displayYear = this.currentYear;
    this.displayMonth = this.currentMonth;
    this.loadCurrentMonth();
  }

  /**
   * 监听日历刷新键变化
   * 同月份数据有更新时，重新加载当前显示月份的数据
   */
  private onCalendarRefreshKeyChanged() {
    console.info(
      `[Calendar] onCalendarRefreshKeyChanged: key=${this.calendarRefreshKey}, displayYear=${this.displayYear}, displayMonth=${this.displayMonth}`);
    // 同月份数据有更新，重新加载当前显示月份的数据
    this.reloadDisplayMonth();
  }

  /**
   * 重新加载当前显示月份数据
   * 用于同月份数据更新后的刷新
   */
  private async reloadDisplayMonth() {
    if (this.displayYear > 0 && this.displayMonth > 0) {
      this.dayCounts = await this.memoService.getMonthDayCountsByCreateTime(this.displayYear, this.displayMonth);
      this.cellData = buildCellDataForMonth(this.displayYear, this.displayMonth, this.dayCounts);
      const nonEmpty = this.cellData.filter(c => !c.isPlaceholder && c.count > 0).length;
      console.info(
        `[Calendar] reloadDisplayMonth 完成: ${this.displayYear}-${this.displayMonth}, nonEmptyDays=${nonEmpty}, totalCells=${this.cellData.length}`);
    }
  }

  /**
   * 加载当前月份数据
   * 从 MemoService 获取当前月份每日创建数量，构建日历单元格数据
   */
  private async loadCurrentMonth() {
    console.info(`[Calendar] loadCurrentMonth: year=${this.currentYear}, month=${this.currentMonth}`);
    if (this.currentYear > 0 && this.currentMonth > 0) {
      this.dayCounts = await this.memoService.getMonthDayCountsByCreateTime(this.currentYear, this.currentMonth);
      this.cellData = buildCellDataForMonth(this.currentYear, this.currentMonth, this.dayCounts);
      const nonEmpty = this.cellData.filter(c => !c.isPlaceholder && c.count > 0).length;
      console.info(`[Calendar] loadCurrentMonth 完成: nonEmptyDays=${nonEmpty}, totalCells=${this.cellData.length}`);
    }
  }

  /**
   * 是否可以向左滑动（查看上个月）
   * @returns true 表示可以向左滑动
   */
  private canGoPrev(): boolean {
    return getMonthIndex(this.availableMonths, this.displayYear, this.displayMonth) > 0;
  }

  /**
   * 是否可以向右滑动（查看下个月）
   * @returns true 表示可以向右滑动
   */
  private canGoNext(): boolean {
    return getMonthIndex(this.availableMonths, this.displayYear, this.displayMonth) < this.availableMonths.length - 1;
  }

  /**
   * 预加载过渡月份数据
   * 滑动时提前加载相邻月份数据，保证动画流畅
   * @param direction 滑动方向：-1 为上个月，1 为下个月
   * @returns 是否可以滑动到目标月份
   */
  private async preloadTransitionMonth(direction: number): Promise<boolean> {
    const idx = getMonthIndex(this.availableMonths, this.displayYear, this.displayMonth);
    console.info(
      `[Calendar] preloadTransitionMonth: direction=${direction}, getMonthIndex()=${idx}, availableMonths.length=${this.availableMonths.length}, displayYear=${this.displayYear}, displayMonth=${this.displayMonth}`);
    const newIdx = idx + direction;
    if (newIdx < 0 || newIdx >= this.availableMonths.length) {
      console.info(`[Calendar] preloadTransitionMonth: OUT OF BOUNDS, newIdx=${newIdx}, returning false`);
      return false;
    }
    const target = this.availableMonths[newIdx];
    this.transitionYear = target.year;
    this.transitionMonth = target.month;
    console.info(`[Calendar] preloadTransitionMonth: loading target=${target.year}-${target.month}`);
    const counts = await this.memoService.getMonthDayCountsByCreateTime(target.year, target.month);
    this.transitionCellData = buildCellDataForMonth(target.year, target.month, counts);
    return true;
  }

  /**
   * 导航到指定月份
   * 执行月份切换动画，更新显示月份和数据
   * @param direction 滑动方向：-1 为上个月，1 为下个月
   */
  private navigateMonth(direction: number) {
    if (this.isTransitionLocked) {
      return;
    }
    const idx = getMonthIndex(this.availableMonths, this.displayYear, this.displayMonth);
    if (idx < 0) {
      return;
    }
    const newIdx = idx + direction;
    if (newIdx < 0 || newIdx >= this.availableMonths.length) {
      return;
    }

    this.isTransitionLocked = true;
    this.transitionDirection = direction;
    this.isSwiping = true;

    const target = this.availableMonths[newIdx];
    this.transitionYear = target.year;
    this.transitionMonth = target.month;

    console.info(
      `[Calendar] navigateMonth: direction=${direction}, from=${this.displayYear}-${this.displayMonth} to=${target.year}-${target.month}`);

    this.memoService.getMonthDayCountsByCreateTime(target.year, target.month).then((counts: Map<number, number>) => {
      this.transitionCellData = buildCellDataForMonth(target.year, target.month, counts);
      this.executeTransition(direction);
    });
  }

  /**
   * 执行月份切换动画
   * 使用 animateTo 实现滑动过渡，完成后更新显示月份和数据
   * @param direction 滑动方向
   */
  private executeTransition(direction: number) {
    const targetX = direction > 0 ? -this.containerWidth : this.containerWidth;

    animateTo({
      duration: 300,
      curve: Curve.EaseOut,
      onFinish: () => {
        setTimeout(() => {
          const nonEmpty =
            this.transitionCellData.filter(c => !c.isPlaceholder && c.count > 0).map(c => `${c.day}:${c.count}`);
          console.info(
            `[Calendar] executeTransition setTimeout: setting displayYear=${this.transitionYear}, displayMonth=${this.transitionMonth}, nonEmptyDays=[${nonEmpty.join(
              ',')}]`);
          this.displayYear = this.transitionYear;
          this.displayMonth = this.transitionMonth;
          this.cellData = this.transitionCellData;
          this.dayCounts = new Map();
          this.swipeOffsetX = 0;
          this.isSwiping = false;
          this.transitionCellData = [];
          this.isTransitionLocked = false;
        }, 50);
      }
    }, () => {
      this.swipeOffsetX = targetX;
    });
  }

  /**
   * 处理滑动更新
   * 根据手势偏移更新滑动位置，预加载相邻月份数据
   * @param offsetX 当前手势偏移量
   */
  private handleSwipeUpdate(offsetX: number) {
    if (this.isTransitionLocked) {
      return;
    }

    if (!this.isSwiping && Math.abs(offsetX) > 10) {
      const direction = offsetX > 0 ? -1 : 1;
      const idx = getMonthIndex(this.availableMonths, this.displayYear, this.displayMonth);
      const newIdx = idx + direction;
      console.info(
        `[Calendar] handleSwipeUpdate: offsetX=${offsetX}, direction=${direction}, idx=${idx}, newIdx=${newIdx}, availableMonths.length=${this.availableMonths.length}`);
      if (newIdx < 0 || newIdx >= this.availableMonths.length) {
        return;
      }
      this.transitionDirection = direction;
      this.isSwiping = true;
      this.preloadTransitionMonth(direction);
    }

    if (this.isSwiping) {
      const maxOffset = this.containerWidth > 0 ? this.containerWidth : 360;
      this.swipeOffsetX = Math.max(-maxOffset, Math.min(maxOffset, offsetX));
    }
  }

  /**
   * 处理滑动结束
   * 根据滑动距离判断是否切换月份，执行过渡动画或回弹
   * @param offsetX 最终手势偏移量
   */
  private handleSwipeEnd(offsetX: number) {
    if (this.isTransitionLocked) {
      return;
    }

    const threshold = (this.containerWidth > 0 ? this.containerWidth : 360) * 0.3;

    if (Math.abs(offsetX) > threshold && this.isSwiping) {
      this.isTransitionLocked = true;
      const targetX = this.transitionDirection > 0 ? -this.containerWidth : this.containerWidth;

      animateTo({
        duration: 250,
        curve: Curve.EaseOut,
        onFinish: () => {
          setTimeout(() => {
            const nonEmpty =
              this.transitionCellData.filter(c => !c.isPlaceholder && c.count > 0).map(c => `${c.day}:${c.count}`);
            console.info(
              `[Calendar] swipe setTimeout: setting displayYear=${this.transitionYear}, displayMonth=${this.transitionMonth}, nonEmptyDays=[${nonEmpty.join(
                ',')}]`);
            this.displayYear = this.transitionYear;
            this.displayMonth = this.transitionMonth;
            this.cellData = this.transitionCellData;
            this.dayCounts = new Map();
            this.swipeOffsetX = 0;
            this.isSwiping = false;
            this.transitionCellData = [];
            this.isTransitionLocked = false;
          }, 50);
        }
      }, () => {
        this.swipeOffsetX = targetX;
      });
    } else {
      animateTo({
        duration: 200,
        curve: Curve.EaseOut,
        onFinish: () => {
          setTimeout(() => {
            this.isSwiping = false;
            this.transitionCellData = [];
          }, 50);
        }
      }, () => {
        this.swipeOffsetX = 0;
      });
    }
  }

  /**
   * 处理日期点击
   * 显示气泡提示，展示该日期的笔记创建数量
   * @param day 日期（1-31）
   * @param count 当天创建的笔记数量
   */
  private handleDayClick(day: number, count: number) {
    const dateStr =
      `${this.displayYear}-${this.displayMonth.toString().padStart(2, '0')}-${day.toString().padStart(2, '0')}`;
    console.info(
      `[Calendar] handleDayClick: day=${day}, count=${count}, displayYear=${this.displayYear}, displayMonth=${this.displayMonth}, dateStr=${dateStr}`);
    this.tooltipText = `${dateStr} 创建了${count} 条笔记`;
    this.tooltipVisible = true;

    if (this.tooltipTimer !== -1) {
      clearTimeout(this.tooltipTimer);
    }
    this.tooltipTimer = setTimeout(() => {
      this.tooltipVisible = false;
    }, 2500);
  }

  /**
   * 组件构建
   * 渲染学习日历热力图：月份导航、星期头、日历网格、气泡提示
   * 支持左右滑动切换月份，点击日期查看创建数量
   */
  build() {
    Column() {
      // 月份导航栏
      Row() {
        if (this.canGoPrev()) {
          Button() {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(20)
              .fontColor([CommonConstants.TEXT_COLOR])
              .fontWeight(FontWeight.Bold)
          }
          .width(24)
          .height(24)
          .backgroundColor(CommonConstants.CALENDAR_BUTTON_BG)
          .borderRadius(12)
          .onClick(() => {
            this.navigateMonth(-1);
          });

        } else {
          Button() {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(20)
              .fontColor([CommonConstants.TEXT_COLOR_SECONDARY])
          }
          .width(24)
          .height(24)
          .backgroundColor(CommonConstants.CALENDAR_BUTTON_DISABLED_BG)
          .borderRadius(12)
        }

        Text(`${this.displayYear}年${this.displayMonth}月`)
          .fontSize(18)
          .fontWeight('Bold')
          .fontColor(CommonConstants.TEXT_COLOR)
          .margin({ left: 16, right: 16 });

        if (this.canGoNext()) {
          Button() {
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(20)
              .fontColor([CommonConstants.TEXT_COLOR])
              .fontWeight(FontWeight.Bold)
          }
          .width(24)
          .height(24)
          .backgroundColor(CommonConstants.CALENDAR_BUTTON_BG)
          .borderRadius(12)
          .onClick(() => {
            this.navigateMonth(1);
          });

        } else {
          Button() {
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(20)
              .fontColor([CommonConstants.TEXT_COLOR_SECONDARY])
          }
          .width(24)
          .height(24)
          .backgroundColor(CommonConstants.CALENDAR_BUTTON_DISABLED_BG)
          .borderRadius(12)
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 10 });

      // 气泡提示
      if (this.tooltipVisible) {
        Text(this.tooltipText)
          .fontSize(12)
          .fontColor(CommonConstants.TEXT_COLOR_WHITE)
          .backgroundColor(CommonConstants.TEXT_COLOR)
          .borderRadius(10)
          .padding({
            left: 10,
            right: 10,
            top: 6,
            bottom: 6
          })
          .textAlign(TextAlign.Center)
          .margin({ bottom: 8 });
      }

      // 星期头
      Row() {
        ForEach(WEEKDAY_LABELS, (label: string) => {
          Text(label)
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
            .textAlign(TextAlign.Center)
            .layoutWeight(1);
        });
      }
      .width('100%')
      .margin({ bottom: 4 });

      // 日历网格（带动画）
      Stack() {
        // 当前月份
        Column() {
          Column() {
            ForEach(generateRowIndices(getRowCount(this.cellData)), (row: number) => {
              Row() {
                ForEach(WEEK_COLS, (col: number) => {
                  if (this.cellData.length > 0 && this.cellData[row * 7 + col].isPlaceholder) {
                    Column()
                      .layoutWeight(1)
                      .aspectRatio(1)
                      .margin(12);
                  } else if (this.cellData.length > 0) {
                    Column() {
                      Text(this.cellData[row * 7 + col].day.toString())
                        .fontSize(16)
                        .width('100%')
                        .textAlign(TextAlign.Center)
                        .fontColor(this.cellData[row * 7 + col].count > 0 ? CommonConstants.TEXT_COLOR_WHITE :
                          CommonConstants.TEXT_COLOR_SECONDARY);
                    }
                    .layoutWeight(1)
                    .aspectRatio(1)
                    .backgroundColor(this.cellData[row * 7 + col].color)
                    .borderRadius(8)
                    .margin(4)
                    .justifyContent(FlexAlign.Center)
                    .alignItems(HorizontalAlign.Center)
                    .onClick(() => {
                      this.handleDayClick(this.cellData[row * 7 + col].day, this.cellData[row * 7 + col].count);
                    });
                  }
                }, (col: number) => `${this.displayYear}_${this.displayMonth}_r${row}c${col}`);
              }
              .width('100%');
            }, (row: number) => `${this.displayYear}_${this.displayMonth}_row${row}`);
          }
          .width('100%');
        }
        .width('100%')
        .translate({ x: this.swipeOffsetX })

        // 过渡月份（滑动时可见）
        if (this.isSwiping && this.transitionCellData.length > 0) {
          Column() {
            Column() {
              ForEach(generateRowIndices(getRowCount(this.transitionCellData)), (row: number) => {
                Row() {
                  ForEach(WEEK_COLS, (col: number) => {
                    if (this.transitionCellData[row * 7 + col].isPlaceholder) {
                      Column()
                        .layoutWeight(1)
                        .aspectRatio(1)
                        .margin(12);
                    } else {
                      Column() {
                        Text(this.transitionCellData[row * 7 + col].day.toString())
                          .fontSize(16)
                          .width('100%')
                          .textAlign(TextAlign.Center)
                          .fontColor(
                            this.transitionCellData[row * 7 + col].count > 0 ? CommonConstants.TEXT_COLOR_WHITE :
                              CommonConstants.TEXT_COLOR_SECONDARY);
                      }
                      .layoutWeight(1)
                      .aspectRatio(1)
                      .backgroundColor(this.transitionCellData[row * 7 + col].color)
                      .borderRadius(8)
                      .margin(4)
                      .justifyContent(FlexAlign.Center)
                      .alignItems(HorizontalAlign.Center)
                      .onClick(() => {
                        this.handleDayClick(this.transitionCellData[row * 7 + col].day,
                          this.transitionCellData[row * 7 + col].count);
                      });
                    }
                  }, (col: number) => `t_${this.transitionYear}_${this.transitionMonth}_r${row}c${col}`);
                }
                .width('100%');
              }, (row: number) => `t_${this.transitionYear}_${this.transitionMonth}_row${row}`);
            }
            .width('100%');
          }
          .width('100%')
          .translate({ x: this.swipeOffsetX + this.transitionDirection * this.containerWidth })
        }
      }
      .width('100%')
      .clip(true);
    }
    .width('100%')
    .padding(12)
    .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
    .borderRadius(12)
    .shadow(CommonConstants.SHADOW_LIGHT_BG)
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      this.containerWidth = newValue.width as number;
    })
    .gesture(
      PanGesture({ direction: PanDirection.Horizontal, distance: 5 })
        .onActionUpdate((event: GestureEvent) => {
          this.handleSwipeUpdate(event.offsetX);
        })
        .onActionEnd((event: GestureEvent) => {
          this.handleSwipeEnd(event.offsetX);
        })
    );
  }
}
