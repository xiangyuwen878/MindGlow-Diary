/**
 * CategoryPage — 分类浏览页面
 * 职责：按年份和月份展示笔记统计，支持侧边栏年份选择、月份列表、排序和刷新
 *
 * 使用方：MainPage（作为底部导航第二个 Tab 挂载）
 * 初始化：由 MainPage 通过 @Prop 传入 isActiveTab 和 refreshTrigger，页面自行初始化 CategoryService
 */

import CommonConstants from '../../constants/CommonConstants';
import { RouterUtils } from '../../utils/RouterUtils';
import { MonthDetailRouteParams } from '../../constants/RouterParams';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { appStateManager, AppStateKeys, EventData } from '../../utils/AppStateManager';
import { CategoryService } from '../../services/CategoryService';
import { appStore } from '../../store/store';

/**
 * 年份项接口
 * 用于分类页年份列表展示
 */
interface YearItem {
  id: number;
  year: string;
  count: number;
}

/**
 * 月份项接口
 * 用于分类页月份列表展示
 */
interface MonthItem {
  id: number;
  name: string;
  count: number;
  color: string;
}

const DOMAIN = 0x0000;
const TAG = 'CategoryPage';

/**
 * 分类浏览页面
 * 职责：按年份和月份展示笔记统计，支持侧边栏年份选择、月份列表、排序和刷新
 */
@Entry
@Component
export struct CategoryPage {
  /** 年份侧边栏是否打开 */
  @State isSidebarOpen: boolean = false;
  /** 月份列表是否正序排列 */
  @State isAscending: boolean = true;
  /** 年份列表是否正序排列 */
  @State isYearAscending: boolean = false;
  /** 当前选中的年份 */
  @State currentYear: string = '';
  /** 是否正在下拉刷新 */
  @State isRefreshing: boolean = false;
  /** 是否首次加载（用于显示全屏加载状态） */
  @State isInitialLoading: boolean = true;
  /** 是否正在加载数据 */
  @State isLoading: boolean = true;
  /** 是否正在加载月份数据 */
  @State isLoadingMonths: boolean = false;
  /** 列表刷新键（月份数据加载成功后递增，强制 ForEach 刷新） */
  @State refreshKey: number = 0;
  /** 年份统计列表 */
  @State years: YearItem[] = [];
  /** 月份统计列表 */
  @State months: MonthItem[] = [];
  /** 底部导航栏可见性（由子组件/侧边栏控制） */
  @Consume bottomNavVisible: boolean;
  /** 是否当前激活的 Tab（由 MainPage 控制） */
  @Prop @Watch('onActiveChanged') isActiveTab: boolean = false;
  /** 导航返回刷新触发器（由 MainPage.onPageShow 驱动，值变化时触发刷新） */
  @Prop @Watch('onRefreshTriggerChanged') refreshTrigger: number = 0;
  /** 分类服务单例 */
  private categoryService: CategoryService = CategoryService.getInstance();
  /** 应用上下文 */
  private context: common.Context | null = null;
  /** 数据变更事件回调（用于在笔记增删改后刷新分类数据） */
  private dataChangedCallback = (eventData?: EventData) => {
    if (eventData) {
      this.loadYearData();
    }
  };

  /**
   * 页面显示时触发（生命周期钩子）
   * 初始化 CategoryService，加载年份数据，订阅数据变更事件
   */
  aboutToAppear() {
    this.context = getContext(this) as common.Context;
    if (!this.context) {
      hilog.error(DOMAIN, TAG, 'aboutToAppear: context is null');
      return;
    }
    hilog.info(DOMAIN, TAG, 'aboutToAppear: initializing CategoryService and loading year data');
    this.categoryService.init(this.context).then(() => {
      this.loadYearData();
    }).catch((error: Error) => {
      hilog.error(DOMAIN, TAG, 'aboutToAppear: init failed: %{public}s', String(error));
      this.loadYearData();
    });
    appStateManager.on('dataChanged', this.dataChangedCallback);
  }

  /**
   * 页面消失时触发（生命周期钩子）
   * 取消订阅数据变更事件，清空年份和月份数据
   */
  aboutToDisappear() {
    appStateManager.off('dataChanged', this.dataChangedCallback);
    this.years = [];
    this.months = [];
  }

  /**
   * 页面显示时触发
   * 检查是否需要刷新（由 AppStore 的刷新标志控制）
   */
  onPageShow() {
    if (appStateManager.getRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED)) {
      this.loadYearData();
      appStateManager.clearRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED);
    }
  }

  /**
   * Tab 切换监听
   * 功能：当从其他 Tab 切回分类页时，刷新分类数据
   */
  private async onActiveChanged() {
    if (this.isActiveTab && !this.isInitialLoading) {
      hilog.info(DOMAIN, TAG, 'onActiveChanged: Tab 切换到分类页，刷新数据');
      await this.loadYearData();
    }
  }

  /**
   * 导航返回监听
   * 当从其他页面（如 MonthDetailPage）返回时，刷新分类数据
   */
  private async onRefreshTriggerChanged() {
    if (this.refreshTrigger > 0 && !this.isInitialLoading) {
      hilog.info(DOMAIN, TAG, 'onRefreshTriggerChanged: 从其他页面返回，刷新数据');
      await this.loadYearData();
    }
  }

  /**
   * 切换侧边栏
   * 打开/关闭年份选择侧边栏
   */
  toggleSidebar() {
    this.isSidebarOpen = !this.isSidebarOpen;
    this.bottomNavVisible = !this.isSidebarOpen;
  }

  /**
   * 切换月份排序
   * 在正序/倒序之间切换，并重新排序月份列表
   */
  toggleSort() {
    this.isAscending = !this.isAscending;
    this.sortMonths();
  }

  /**
   * 切换年份排序
   * 在正序/倒序之间切换，并重新排序年份列表
   */
  toggleYearSort() {
    this.isYearAscending = !this.isYearAscending;
    this.sortYears();
  }

  /**
   * 月份排序
   * 根据 isAscending 状态对月份列表排序
   */
  sortMonths() {
    if (this.isAscending) {
      this.months.sort((a, b) => a.id - b.id);
    } else {
      this.months.sort((a, b) => b.id - a.id);
    }
  }

  /**
   * 年份排序
   * 根据 isYearAscending 状态对年份列表排序
   */
  sortYears() {
    if (this.isYearAscending) {
      this.years.sort((a, b) => parseInt(a.year) - parseInt(b.year));
    } else {
      this.years.sort((a, b) => parseInt(b.year) - parseInt(a.year));
    }
  }

  /**
   * 加载年份数据
   * 从 CategoryService 获取年份统计列表，自动选中首个年份并加载对应月份数据
   */
  async loadYearData() {
    const isInitialLoad = this.isInitialLoading;
    this.isLoading = true;
    const savedYear = this.currentYear;
    try {
      const yearData = await this.categoryService.getYearsWithCount();
      hilog.info(DOMAIN, TAG, 'loadYearData: got %{public}d years from service', yearData.length);
      this.years = yearData.map((item, index): YearItem => ({
        id: index + 1,
        year: item.year,
        count: item.count
      }));

      if (this.years.length > 0) {
        const yearExists = this.years.some(y => y.year === savedYear);
        if (savedYear && yearExists) {
          this.currentYear = savedYear;
        } else {
          this.currentYear = this.years[0].year;
        }
        hilog.info(DOMAIN, TAG, 'loadYearData: selectedYear=%{public}s, loading months', this.currentYear);
        await this.loadMonthData();
      } else {
        hilog.warn(DOMAIN, TAG, 'loadYearData: no years found, database may be empty');
        this.months = [];
      }
      this.sortYears();
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'loadYearData failed: %{public}s', msg);
    } finally {
      this.isLoading = false;
      if (isInitialLoad) {
        this.isInitialLoading = false;
      }
    }
  }

  /**
   * 加载月份数据
   * 从 CategoryService 获取选定年份的月份统计，映射为带颜色的月份列表
   */
  async loadMonthData() {
    try {
      this.isLoadingMonths = true;
      this.months = [];
      const yearNum = parseInt(this.currentYear);
      const monthData = await this.categoryService.getMonthsWithCount(yearNum);
      hilog.info(DOMAIN, TAG, 'loadMonthData: year=%{public}d, got %{public}d months from service', yearNum,
        monthData.length);

      const monthNames =
        ['一月', '二月', '三月', '四月', '五月', '六月', '七月', '八月', '九月', '十月', '十一月', '十二月'];
      const monthMap = new Map<number, number>();
      monthData.forEach(item => {
        monthMap.set(item.month, item.count);
      });

      const newMonths = monthNames.map((name, index): MonthItem => {
        const monthNumber = index + 1;
        const count = monthMap.get(monthNumber) || 0;
        return {
          id: monthNumber,
          name: name,
          count: count,
          color: CommonConstants.PRESET_COLORS[index % CommonConstants.PRESET_COLORS.length]
        };
      });

      const monthsWithData = newMonths.filter(m => m.count > 0).length;
      hilog.info(DOMAIN, TAG, 'loadMonthData: %{public}d months have data out of 12', monthsWithData);

      this.months = this.isAscending
        ? [...newMonths].sort((a, b) => a.id - b.id)
        : [...newMonths].sort((a, b) => b.id - a.id);

      this.refreshKey = this.refreshKey + 1;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'loadMonthData failed: %{public}s', msg);
    } finally {
      this.isLoadingMonths = false;
    }
  }

  /**
   * 刷新数据
   * 下拉刷新时重新加载年份数据
   */
  async refreshData() {
    try {
      await this.loadYearData();
    } finally {
      this.isRefreshing = false;
    }
  }

  /**
   * 选择年份
   * 点击年份项后更新当前年份，加载对应月份数据
   * @param yearItem 选中的年份项
   */
  async handleYearSelect(yearItem: YearItem) {
    this.currentYear = yearItem.year;
    appStore.setSelectedYear(parseInt(yearItem.year));
    this.isSidebarOpen = false;
    this.bottomNavVisible = true;
    this.isLoadingMonths = true;
    try {
      await this.loadMonthData();
    } finally {
      this.isLoadingMonths = false;
    }
  }

  /**
   * 自定义刷新指示器
   * 下拉刷新时显示的自定义刷新组件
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
   * 页面构建方法
   * 构建分类页 UI：标题栏、月份列表、年份侧边栏
   */
  build() {
    Column() {
      Row() {
        Row() {
          SymbolGlyph($r('sys.symbol.line_3_horizontal'))
            .fontSize(20)
            .fontColor([CommonConstants.TEXT_COLOR_WHITE])
            .fontWeight(FontWeight.Bold)
            .onClick(() => {
              this.toggleSidebar();
            });
        }
        .width(36)
        .height(36)
        .backgroundColor('rgba(255, 255, 255, 0.2)')
        .borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)

        Row() {
          Text('分类')
            .fontSize(22).fontWeight('Bold').fontColor(CommonConstants.TEXT_COLOR_WHITE);
          Text(this.currentYear + '年')
            .fontSize(16).fontColor(CommonConstants.TEXT_COLOR_WHITE).margin({ left: 12 });
        }
        .flexGrow(1).justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

        Row() {
          SymbolGlyph(this.isAscending ? $r('sys.symbol.arrow_up') : $r('sys.symbol.arrow_down'))
            .fontSize(18)
            .fontColor([CommonConstants.TEXT_COLOR_WHITE])
            .fontWeight(FontWeight.Bold)
            .onClick(() => {
              this.toggleSort();
            });
        }
        .width(36)
        .height(36)
        .backgroundColor('rgba(255, 255, 255, 0.2)')
        .borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .padding({
        left: 16,
        right: 16,
        top: 5,
        bottom: 5
      })
      .backgroundColor(CommonConstants.THEME_COLOR)
      .justifyContent(FlexAlign.SpaceBetween)

      Stack() {
        Column() {
          if (this.isInitialLoading) {
            Column() {
              LoadingProgress().width(40).height(40)
              Text('加载中...').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 8 })
            }
            .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
          } else if (this.years.length === 0) {
            Column() {
              Text('暂无数据').fontSize(16).fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
              Text('点击首页的+按钮创建第一条笔记')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                .margin({ top: 8 });
            }
            .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
          } else {
            Refresh({ refreshing: $$this.isRefreshing, builder: this.refreshBuilder() }) {
              if (this.isLoadingMonths) {
                Column() {
                  LoadingProgress().width(40).height(40)
                  Text('加载月份数据中...')
                    .fontSize(14)
                    .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                    .margin({ top: 8 })
                }
                .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
              } else {
                List({ space: 12 }) {
                  ForEach(this.months, (month: MonthItem) => {
                    ListItem() {
                      Row() {
                        Text(month.name)
                          .fontSize(18)
                          .fontWeight('Medium')
                          .fontColor(CommonConstants.TEXT_COLOR)
                          .width('30%')
                          .margin({ left: 8 });
                        Divider().width(1).height('60%').color(CommonConstants.DIVIDER_COLOR);
                        Row() {
                          Text(`${month.count} 条`).fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
                        }
                        .width('60%').justifyContent(FlexAlign.End);
                      }
                      .width(CommonConstants.CARD_WIDTH)
                      .height(60)
                      .padding({ left: 16, right: 16 })
                      .backgroundColor(month.count > 0 ? month.color : CommonConstants.TEXT_COLOR_WHITE)
                      .borderRadius(30)
                      .shadow(CommonConstants.SHADOW_COLOR_BG)
                      .onClick(() => {
                        if (month.count > 0) {
                          RouterUtils.navigateTo<MonthDetailRouteParams>('ui/pages/MonthDetailPage',
                            { year: parseInt(this.currentYear), month: month.id });
                        }
                      });
                    }
                    .width('100%')
                  }, (month: MonthItem) => `${month.id}-${this.refreshKey}`);

                  ListItem() {
                    Column()
                      .height(5)
                      .width('100%')
                      .backgroundColor(Color.Transparent)
                  }
                  .width('100%')
                }
                .width('100%')
                .height('100%')
                .padding({ top: 5, bottom: 100 })
                .scrollBar(BarState.Auto)
              }
            }
            .onRefreshing(() => {
              this.refreshData();
            })
          }
        }
        .width('100%')
        .height('100%')
        .padding({ top: 5, bottom: 16 })

        if (this.isSidebarOpen) {
          Column() {
            Row() {
              Text('年份')
                .fontSize(18)
                .fontWeight('Bold')
                .fontColor(CommonConstants.TEXT_COLOR_WHITE)
                .textAlign(TextAlign.Center)
                .width(CommonConstants.SIDEBAR_HEADER_TEXT_WIDTH);
              SymbolGlyph(this.isYearAscending ? $r('sys.symbol.arrow_up') : $r('sys.symbol.arrow_down'))
                .fontSize(18)
                .fontColor([CommonConstants.TEXT_COLOR_WHITE])
                .fontWeight(FontWeight.Bold)
                .onClick(() => {
                  this.toggleYearSort();
                });
            }
            .width('100%')
            .padding(5)
            .backgroundColor(CommonConstants.THEME_COLOR)
            .justifyContent(FlexAlign.SpaceBetween)

            Scroll() {
              Column() {
                if (this.years.length === 0) {
                  Text('暂无数据')
                    .fontSize(16)
                    .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                    .padding(8)
                    .alignSelf(ItemAlign.Center);
                } else {
                  ForEach(this.years, (year: YearItem) => {
                    Row() {
                      Text(year.year + '年')
                        .fontSize(18)
                        .fontWeight(this.currentYear === year.year ? 'Bold' : 'Medium')
                        .fontColor(this.currentYear === year.year ? CommonConstants.TEXT_COLOR :
                          CommonConstants.TEXT_COLOR_SECONDARY);
                      Text(` ${year.count} 条`)
                        .fontSize(16)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
                    }
                    .justifyContent(FlexAlign.Center)
                    .width('100%')
                    .padding(5)
                    .borderWidth({ bottom: 1 })
                    .borderColor({ bottom: CommonConstants.DIVIDER_COLOR })
                    .onClick(() => {
                      this.handleYearSelect(year);
                    })
                  });
                }
              }
              .width('100%')
            }
            .width('100%').flexGrow(1)
          }
          .width(CommonConstants.SIDEBAR_WIDTH)
          .height('100%')
          .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
          .position({ x: 0, y: 0 })
          .zIndex(101)

          Column() {
          }
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0, 0, 0, 0.5)')
          .position({ x: 0, y: 0 })
          .zIndex(100)
          .onClick(() => {
            this.isSidebarOpen = false;
            this.bottomNavVisible = true;
          });
        }
      }
      .width('100%')
      .flexGrow(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(CommonConstants.BACKGROUND_COLOR)
  }
}

