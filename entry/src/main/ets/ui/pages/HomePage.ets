/**
 * HomePage — 应用首页
 * 职责：展示最近的笔记、名言、搜索功能和导入导出功能
 *
 * 使用方：MainPage（作为 Tab 页面挂载）
 * 初始化：由 MainPage 通过 @Prop 传入 isActiveTab 和 refreshTrigger，页面自行初始化 MemoService/HomeService
 */

// ==================== 模块导入区域 ====================

// 导入通用常量（主题色、文本颜色等）
import CommonConstants from '../../constants/CommonConstants';
// 导入路由工具类，用于页面跳转
import { RouterUtils } from '../../utils/RouterUtils';
// 导入路由参数类型定义
import { DetailRouteParams } from '../../constants/RouterParams';
// 导入笔记和名言数据模型
import { Memo, Quote, MonthData, StatsData } from '../../data/model/DataModel';
// 导入AbilityKit的common模块，获取应用上下文
import { common } from '@kit.AbilityKit';
// 导入日志工具
import { hilog } from '@kit.PerformanceAnalysisKit';
// 导入日期处理工具
import { DateUtils } from '../../utils/DateUtils';

// 导入子组件
import { SearchAreaComponent } from '../components/SearchAreaComponent';
import { ImportExportComponent } from '../components/ImportExportComponent';
import { QuoteComponent } from '../components/QuoteComponent';
import { StatsCardComponent } from '../components/StatsCardComponent';
import { CalendarComponent } from '../components/CalendarComponent';

// 导入服务
import { MemoService } from '../../services/MemoService';
import { HomeService } from '../../services/HomeService';

// ==================== 常量定义区域 ====================

// 日志域标识，用于区分不同模块的日志
const DOMAIN = 0x0000;
// 日志标签，标识当前页面
const TAG = 'HomePage';

// ==================== 页面组件定义区域 ====================

/**
 * 应用首页
 * 职责：展示最近的笔记、名言、搜索功能和导入导出功能
 */
@Entry
@Component
export struct HomePage {
  /** 内容展示状态 */
  /** 当前显示的名言 */
  @State currentQuote: Quote = new Quote(0, '加载中...', '');
  /** 最新笔记 */
  @State latestMemo: Memo | null = null;
  /** 最近访问的笔记 */
  @State recentMemo: Memo | null = null;
  /** 学习数据看板 */
  @State statsData: StatsData = { totalNotes: 0, weeklyNew: 0, consecutiveDays: 0 };
  /** 日历热力图 */
  @State availableMonths: MonthData[] = [];
  /** 日历当前年份 */
  @State calendarYear: number = 0;
  /** 日历当前月份 */
  @State calendarMonth: number = 0;
  /** 热力图强制刷新键（每次 loadCalendar 成功 +1） */
  @State calendarRefreshKey: number = 0;
  /** 随机心理学知识 */
  @State randomKnowledgeMemo: Memo | null = null;
  /** 是否首次加载（用于显示全屏加载状态） */
  @State @Watch('onInitialLoadingChanged') isInitialLoading: boolean = true;
  /** 是否正在加载数据 */
  @State isLoading: boolean = true;
  /** 是否正在下拉刷新 */
  @State isRefreshing: boolean = false;
  /** 是否当前激活的 Tab（由 MainPage 控制） */
  @Prop @Watch('onActiveChanged') isActiveTab: boolean = true;
  /** 导航返回刷新触发器（由 MainPage.onPageShow 驱动，值变化时触发刷新） */
  @Prop @Watch('onRefreshTriggerChanged') refreshTrigger: number = 0;
  /** 数据管理菜单显示状态 */
  @State isManageMenuVisible: boolean = false;
  @Consume bottomNavVisible: boolean;
  /** 搜索激活状态（搜索状态与逻辑由 SearchAreaComponent 自持，此处仅用于控制内容区与悬浮按钮） */
  @State searchActive: boolean = false;
  /** Tab 切回首页时退出搜索（转发给 SearchAreaComponent，由 MainPage 驱动） */
  @Prop searchExitTrigger: number = 0;
  // ==================== 私有成员变量区域 ====================

  /** 笔记服务单例 */
  private memoService: MemoService = MemoService.getInstance();
  /** 首页服务单例 */
  private homeService: HomeService = HomeService.getInstance();
  /** 应用上下文 */
  private context: common.Context | null = null;

  // ==================== 生命周期方法区域 ====================

  /**
   * 页面即将显示时触发（生命周期钩子）
   * 功能：
   * 1. 获取应用上下文
   * 2. 加载数据
   */
  aboutToAppear() {
    hilog.info(DOMAIN, TAG, 'aboutToAppear: 页面即将显示');
    // 获取上下文
    this.context = getContext(this) as common.Context;
    hilog.info(DOMAIN, TAG, 'aboutToAppear: 获取context: %{public}s', this.context ? '成功' : '失败');

    // 初始化搜索服务（SearchAreaComponent 内部处理）与笔记服务
    if (this.context) {
      this.memoService.init(this.context).then(() => {
        hilog.info(DOMAIN, TAG, 'memoService init completed');
      }).catch((error: Error) => {
        hilog.error(DOMAIN, TAG, 'memoService init failed: %{public}s', String(error));
      });
    }

    // 首次加载数据
    if (this.isLoading) {
      hilog.info(DOMAIN, TAG, 'aboutToAppear: 首次加载，调用loadData');
      this.loadData();
    }
  }

  /**
   * 页面销毁时触发（生命周期钩子）
   */
  aboutToDisappear() {
    hilog.info(DOMAIN, TAG, 'aboutToDisappear: 页面即将销毁');
  }

  /**
   * 监听 isInitialLoading 状态变化
   * 功能：记录首次加载状态切换的时机，用于排查 UI 渲染问题
   */
  private onInitialLoadingChanged() {
    hilog.info(DOMAIN, TAG, 'isInitialLoading 变为: ' + this.isInitialLoading);
  }

  // ==================== 事件处理方法区域 ====================

  /**
   * Tab 切换监听
   * 功能：当从其他 Tab 切回首页时，刷新展示数据（学习看板、最新笔记、最近访问、热力图）
   */
  private async onActiveChanged() {
    hilog.info(DOMAIN, TAG, 'onActiveChanged: isActiveTab=%{public}s, isInitialLoading=%{public}s',
      String(this.isActiveTab), String(this.isInitialLoading));
    if (this.isActiveTab && !this.isInitialLoading) {
      hilog.info(DOMAIN, TAG, 'onActiveChanged: 条件满足，开始刷新');
      await this.refreshDisplayData();
    } else {
      hilog.info(DOMAIN, TAG, 'onActiveChanged: 条件不满足，跳过刷新');
    }
  }

  /**
   * 导航返回监听
   * 功能：当从其他页面（如 EditPage、DetailPage）返回时，刷新展示数据
   */
  private async onRefreshTriggerChanged() {
    hilog.info(DOMAIN, TAG,
      'onRefreshTriggerChanged: refreshTrigger=%{public}d, isActiveTab=%{public}s, isInitialLoading=%{public}s',
      this.refreshTrigger, String(this.isActiveTab), String(this.isInitialLoading));
    if (this.refreshTrigger > 0 && !this.isInitialLoading) {
      hilog.info(DOMAIN, TAG, 'onRefreshTriggerChanged: 条件满足，开始刷新');
      await this.refreshDisplayData();
    } else {
      hilog.info(DOMAIN, TAG, 'onRefreshTriggerChanged: 条件不满足，跳过刷新');
    }
  }

  // ==================== 数据加载方法区域 ====================

  /**
   * 加载所有数据
   * 功能：
   * 1. 初始化数据库连接
   * 2. 并行加载名言、最新笔记、最近访问笔记
   */
  async loadData() {
    hilog.info(DOMAIN, TAG, 'loadData: 开始加载数据');
    const isInitialLoad = this.isInitialLoading;
    this.isLoading = true;

    // 添加超时机制，确保即使数据库初始化失败也能设置isLoading=false
    const timeoutPromise = new Promise<void>((_, reject) => {
      setTimeout(() => reject(new Error('数据加载超时')), 15000);
    });

    try {
      await Promise.race([
        this.actualLoadData(),
        timeoutPromise
      ]);
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'loadData failed: %{public}s', msg);
    } finally {
      hilog.info(DOMAIN, TAG, 'loadData: 结束加载，设置isLoading=false');
      this.isLoading = false;
      if (isInitialLoad) {
        this.isInitialLoading = false;
      }
    }
  }

  /**
   * 实际数据加载逻辑
   */
  private async actualLoadData() {
    // 检查context是否存在
    if (!this.context) {
      hilog.error(DOMAIN, TAG, 'loadData: context为null');
      return;
    }

    hilog.info(DOMAIN, TAG, 'loadData: 开始初始化数据库');
    // 初始化数据库
    await this.homeService.init(this.context);
    hilog.info(DOMAIN, TAG, 'loadData: 数据库初始化完成');

    hilog.info(DOMAIN, TAG, 'loadData: 开始并行加载数据');
    // 并行加载数据（提高性能）
    const data = await this.homeService.loadHomeData();
    this.currentQuote = data.quote;
    this.latestMemo = data.latestMemo;
    this.recentMemo = data.recentMemo;
    this.statsData = data.stats;
    this.availableMonths = data.availableMonths;
    this.randomKnowledgeMemo = data.randomMemo;
    this.updateCalendarSelection();
    hilog.info(DOMAIN, TAG, 'loadData: 并行加载完成');
  }

  /**
   * 加载随机名言
   * 从 HomeService 获取一条随机名言，失败时使用默认名言
   */
  async loadRandomQuote() {
    this.currentQuote = await this.homeService.loadQuote();
  }

  /**
   * 加载随机心理学知识
   * 功能：从数据库随机获取一条笔记用于展示
   */
  async loadRandomKnowledge() {
    this.randomKnowledgeMemo = await this.homeService.loadRandomMemo();
  }

  /**
   * 根据可用月份更新日历选中月份
   * 功能：有数据则选最新月份，无数据则使用当前月份，并递增热力图刷新键
   */
  private updateCalendarSelection() {
    hilog.info(DOMAIN, TAG, 'updateCalendarSelection: availableMonths 数量=%{public}d', this.availableMonths.length);
    if (this.availableMonths.length > 0) {
      const latest = this.availableMonths[this.availableMonths.length - 1];
      this.calendarYear = latest.year;
      this.calendarMonth = latest.month;
      hilog.info(DOMAIN, TAG, 'updateCalendarSelection: 选中最新月份 %{public}d-%{public}d', this.calendarYear,
        this.calendarMonth);
    } else {
      const now = new Date();
      this.calendarYear = now.getFullYear();
      this.calendarMonth = now.getMonth() + 1;
      hilog.info(DOMAIN, TAG, 'updateCalendarSelection: 无可用月份，使用当前月份 %{public}d-%{public}d',
        this.calendarYear, this.calendarMonth);
    }
    this.calendarRefreshKey++;
    hilog.info(DOMAIN, TAG, 'updateCalendarSelection: calendarRefreshKey=%{public}d', this.calendarRefreshKey);
  }

  /**
   * 刷新名言
   * 功能：重新加载一条随机名言
   */
  async refreshQuote() {
    hilog.info(DOMAIN, TAG, 'refreshQuote: 刷新名言');
    await this.loadRandomQuote();
  }

  /**
   * 下拉刷新
   * 功能：刷新展示数据（学习看板、最新笔记、最近访问、热力图），不刷新名言和随机一条
   */
  async onRefresh() {
    hilog.info(DOMAIN, TAG, 'onRefresh: 下拉刷新触发');
    await this.refreshDisplayData();
    this.isRefreshing = false;
    hilog.info(DOMAIN, TAG, 'onRefresh: 下拉刷新完成');
  }

  /**
   * 刷新展示数据
   * 刷新学习看板、最新笔记、最近访问、热力图，不刷新名言和随机一条
   */
  async refreshDisplayData() {
    hilog.info(DOMAIN, TAG, 'refreshDisplayData: 开始刷新展示数据');

    try {
      const data = await this.homeService.loadDisplayData();
      this.latestMemo = data.latestMemo;
      this.recentMemo = data.recentMemo;
      this.statsData = data.stats;
      this.availableMonths = data.availableMonths;
      this.updateCalendarSelection();
      hilog.info(DOMAIN, TAG, 'refreshDisplayData: 展示数据刷新完成');
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'refreshDisplayData failed: %{public}s', msg);
    }
  }

  /**
   * 跳转到笔记详情页
   * 功能：
   * 1. 更新笔记的最后访问时间
   * 2. 导航到详情页
   * @param memo 要查看的笔记对象
   */
  async navigateToDetail(memo: Memo) {
    hilog.info(DOMAIN, TAG,
      'HomePage.navigateToDetail: navigating to detail page for memo id=%{public}d, title=%{public}s', memo.id,
      memo.title);

    // 更新最后访问时间
    try {
      await this.memoService.updateLastViewTime(memo.id);
      hilog.info(DOMAIN, TAG, 'HomePage.navigateToDetail: updated last view time');
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'HomePage.navigateToDetail: failed to update last view time: %{public}s', msg);
    }

    // 导航到详情页
    try {
      const params: DetailRouteParams = { id: memo.id };
      hilog.info(DOMAIN, TAG, 'HomePage.navigateToDetail: calling RouterUtils.navigateTo with params: %{public}s',
        JSON.stringify(params));
      await RouterUtils.navigateTo<DetailRouteParams>('ui/pages/DetailPage', params);
      hilog.info(DOMAIN, TAG, 'HomePage.navigateToDetail: navigation completed');
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'HomePage.navigateToDetail: navigation failed: %{public}s', msg);
    }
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
   * 页面构建
   * 渲染页面 UI，包含：顶部标题栏、搜索区域、学习看板、随机一条、最新笔记、最近访问、学习热力图
   * 支持下拉刷新和导入导出菜单
   */
  build() {
    Stack() {
      // ==================== 页面内容层 ====================
      Column() {
        // ==================== 顶部标题栏区域 ====================
        Row() {
          Text('MindGlow Diary')
            .fontSize(24)
            .fontWeight('Bold')
            .fontColor(CommonConstants.TEXT_COLOR_WHITE);
          Row() {
            SymbolGlyph($r('sys.symbol.gearshape'))
              .fontSize(20)
              .fontColor([CommonConstants.TEXT_COLOR_WHITE])
          }
          .width(36)
          .height(36)
          .backgroundColor('rgba(255, 255, 255, 0.2)')
          .borderRadius(18)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.isManageMenuVisible = true;
            this.bottomNavVisible = false;
          });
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

        // ==================== 搜索区域 ====================
        // 说明：搜索激活时内容区由搜索页接管，首页内容在退出搜索后重建
        SearchAreaComponent({
          searchExitTrigger: this.searchExitTrigger,
          onSearchActiveChange: (active: boolean): void => {
            this.searchActive = active;
          }
        })

        if (!this.searchActive && this.isInitialLoading) {
          Column() {
            LoadingProgress()
              .width(40)
              .height(40)
            Text('加载中...')
              .fontSize(14)
              .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
              .margin({ top: 8 })
          }
          .width('100%')
          .flexGrow(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else if (!this.searchActive) {
          Refresh({ refreshing: $$this.isRefreshing, builder: this.refreshBuilder }) {
            Scroll() {
              Column({
                space: 15
              }) {
                QuoteComponent({
                  currentQuote: this.currentQuote,
                  refreshQuoteCallback: () => {
                    this.refreshQuote();
                  },
                  onEditCallback: () => {
                    RouterUtils.navigateTo<void>('ui/pages/QuoteManagePage');
                  }
                });

                StatsCardComponent({
                  statsData: this.statsData
                });

                Text('随机一条')
                  .fontSize(18)
                  .fontWeight('Medium')
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .margin({ top: 3 });

                if (this.randomKnowledgeMemo) {
                  Stack() {
                    Row() {
                      Column() {
                        Text(this.randomKnowledgeMemo.title)
                          .fontSize(16)
                          .fontWeight('Medium')
                          .fontColor(CommonConstants.TEXT_COLOR);
                        Text(DateUtils.formatToDisplay(this.randomKnowledgeMemo.recordDate))
                          .fontSize(12)
                          .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                          .margin({ top: 4 });
                      }
                      .alignItems(HorizontalAlign.Start)
                      .margin({ left: 12 })

                      Button() {
                        SymbolGlyph($r('sys.symbol.arrow_clockwise'))
                          .fontSize(14)
                          .fontColor([CommonConstants.THEME_COLOR])
                      }
                      .width(24)
                      .height(24)
                      .backgroundColor('transparent')
                      .borderRadius(12)
                      .onClick(() => {
                        this.loadRandomKnowledge();
                      })
                    }
                    .width('100%')
                    .padding(15)
                    .backgroundColor(this.randomKnowledgeMemo.cardColor)
                    .borderRadius(32)
                    .shadow(CommonConstants.SHADOW_COLOR_BG)
                    .justifyContent(FlexAlign.SpaceBetween)
                    .onClick(() => {
                      this.navigateToDetail(this.randomKnowledgeMemo!);
                    })
                    .scale({ x: 1, y: 1 })
                    .animation({
                      duration: 200,
                      curve: Curve.EaseInOut
                    })
                    .stateStyles({
                      pressed: {
                        .scale({ x: 0.98, y: 0.98 })
                      }
                    });
                  }
                  .width('100%')
                } else {
                  Row() {
                    Column() {
                      Text('暂无数据')
                        .fontSize(16)
                        .fontWeight('Medium')
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
                      Text('创建笔记后将随机展示')
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                        .margin({ top: 4 });
                    }
                    .alignItems(HorizontalAlign.Center)
                    .width('100%')
                  }
                  .width('100%')
                  .padding(20)
                  .backgroundColor(CommonConstants.CANCEL_BG)
                  .borderRadius(24)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                  .justifyContent(FlexAlign.SpaceBetween)
                  .scale({ x: 1, y: 1 })
                  .animation({
                    duration: 200,
                    curve: Curve.EaseInOut
                  })
                  .stateStyles({
                    pressed: {
                      .scale({ x: 0.98, y: 0.98 })
                    }
                  })
                }

                Text('最新笔记')
                  .fontSize(18)
                  .fontWeight('Medium')
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .margin({ top: 3 });

                if (this.latestMemo) {
                  Row() {
                    Column() {
                      Text(this.latestMemo.title)
                        .fontSize(16)
                        .fontWeight('Medium')
                        .fontColor(CommonConstants.TEXT_COLOR);
                      Text(DateUtils.formatToDisplay(this.latestMemo.recordDate))
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                        .margin({ top: 4 });
                    }
                    .alignItems(HorizontalAlign.Start)
                    .margin({ left: 12 })
                  }
                  .width('100%')
                  .padding(15)
                  .backgroundColor(this.latestMemo.cardColor)
                  .borderRadius(32)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                  .justifyContent(FlexAlign.SpaceBetween)
                  .onClick(() => {
                    this.navigateToDetail(this.latestMemo!);
                  })
                  .scale({ x: 1, y: 1 })
                  .animation({
                    duration: 200,
                    curve: Curve.EaseInOut
                  })
                  .stateStyles({
                    pressed: {
                      .scale({ x: 0.98, y: 0.98 })
                    }
                  });
                } else {
                  Row() {
                    Column() {
                      Text('暂无数据')
                        .fontSize(16)
                        .fontWeight('Medium')
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
                      Text('点击右下角按钮创建第一条笔记')
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                        .margin({ top: 4 });
                    }
                    .alignItems(HorizontalAlign.Center)
                    .width('100%')
                  }
                  .width('100%')
                  .padding(20)
                  .backgroundColor(CommonConstants.CANCEL_BG)
                  .borderRadius(24)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                  .justifyContent(FlexAlign.SpaceBetween)
                  .scale({ x: 1, y: 1 })
                  .animation({
                    duration: 200,
                    curve: Curve.EaseInOut
                  })
                  .stateStyles({
                    pressed: {
                      .scale({ x: 0.98, y: 0.98 })
                    }
                  })
                }

                Text('最近访问')
                  .fontSize(18)
                  .fontWeight('Medium')
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .margin({ top: 3 });

                if (this.recentMemo) {
                  Row() {
                    Column() {
                      Text(this.recentMemo.title)
                        .fontSize(16)
                        .fontWeight('Medium')
                        .fontColor(CommonConstants.TEXT_COLOR);
                      Text(DateUtils.formatToDisplay(this.recentMemo.recordDate))
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                        .margin({ top: 4 });
                    }
                    .alignItems(HorizontalAlign.Start)
                    .margin({ left: 12 })
                  }
                  .width('100%')
                  .padding(15)
                  .backgroundColor(this.recentMemo.cardColor)
                  .borderRadius(32)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                  .justifyContent(FlexAlign.SpaceBetween)
                  .onClick(() => {
                    this.navigateToDetail(this.recentMemo!);
                  })
                  .scale({ x: 1, y: 1 })
                  .animation({
                    duration: 200,
                    curve: Curve.EaseInOut
                  })
                  .stateStyles({
                    pressed: {
                      .scale({ x: 0.98, y: 0.98 })
                    }
                  });
                } else {
                  Row() {
                    Column() {
                      Text('暂无数据')
                        .fontSize(16)
                        .fontWeight('Medium')
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
                      Text('访问笔记后将显示在这里')
                        .fontSize(12)
                        .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                        .margin({ top: 4 });
                    }
                    .alignItems(HorizontalAlign.Center)
                    .width('100%')
                  }
                  .width('100%')
                  .padding(20)
                  .backgroundColor(CommonConstants.CANCEL_BG)
                  .borderRadius(24)
                  .shadow(CommonConstants.SHADOW_COLOR_BG)
                  .justifyContent(FlexAlign.SpaceBetween)
                  .scale({ x: 1, y: 1 })
                  .animation({
                    duration: 200,
                    curve: Curve.EaseInOut
                  })
                  .stateStyles({
                    pressed: {
                      .scale({ x: 0.98, y: 0.98 })
                    }
                  })
                }

                Text('学习热力图')
                  .fontSize(18)
                  .fontWeight('Medium')
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .margin({ top: 3 });

                CalendarComponent({
                  availableMonths: this.availableMonths,
                  currentYear: this.calendarYear,
                  currentMonth: this.calendarMonth,
                  calendarRefreshKey: this.calendarRefreshKey
                });
              }
              .width(CommonConstants.HOME_CARD_WIDTH)
              .padding({ top: 5, bottom: 100 })
              .justifyContent(FlexAlign.Center)
            }
            .width('100%')
            .height('100%')
            .scrollBar(BarState.Auto)
          }
          .width('100%')
          .layoutWeight(1)
          .onRefreshing(async () => {
            await this.onRefresh();
          })
        }
      }
      .width('100%')
      .height('100%')

      // ==================== 悬浮按钮和弹窗层 ====================
      // 创建按钮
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
      .shadow({
        color: CommonConstants.SHADOW_DEFAULT,
        radius: 8,
        offsetX: 0,
        offsetY: 4
      })
      .zIndex(1)
      // 搜索激活时隐藏新建按钮
      .visibility(this.searchActive ? Visibility.Hidden : Visibility.Visible)
      .onClick(() => {
        RouterUtils.navigateTo<void>('ui/pages/EditPage');
      })

      // 导入导出组件（只在显示菜单时才全屏）
      if (this.isManageMenuVisible) {
        ImportExportComponent({
          loadDataCallback: (): void => {
            this.loadData();
          },
          onCloseCallback: (): void => {
            this.isManageMenuVisible = false;
            this.bottomNavVisible = true;
          },
          context: this.context
        })
          .width('100%')
          .height('100%')
          .position({ x: 0, y: 0 })
          .zIndex(2)
      }
    }
    .width('100%')
    .height('100%')
  }
}
