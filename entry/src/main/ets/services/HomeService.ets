/**
 * HomeService — 首页数据聚合服务
 * 职责：首页全部数据的并行加载与聚合（名言、最新/最近笔记、统计、日历月份、随机知识）
 */

import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Memo, Quote, MonthData, StatsData } from '../data/model/DataModel';
import { MemoService } from './MemoService';
import { QuoteService } from './QuoteService';

const DOMAIN = 0x0000;
const TAG = 'HomeService';

/**
 * 首页完整数据（首次加载时全部拉取）
 */
export interface HomeData {
  quote: Quote;
  latestMemo: Memo | null;
  recentMemo: Memo | null;
  stats: StatsData;
  availableMonths: MonthData[];
  randomMemo: Memo | null;
}

/**
 * 首页展示数据（下拉刷新 / 切回 Tab 时仅刷新这一子集，不刷新名言与随机知识）
 */
export interface HomeDisplayData {
  latestMemo: Memo | null;
  recentMemo: Memo | null;
  stats: StatsData;
  availableMonths: MonthData[];
}

export class HomeService {
  private static instance: HomeService;
  private memoService: MemoService;
  private quoteService: QuoteService;

  private constructor() {
    this.memoService = MemoService.getInstance();
    this.quoteService = QuoteService.getInstance();
  }

  /**
   * 获取单例实例
   * @returns HomeService 单例
   */
  public static getInstance(): HomeService {
    if (!HomeService.instance) {
      HomeService.instance = new HomeService();
    }
    return HomeService.instance;
  }

  /**
   * 初始化数据库连接（内部为 MemoService.init，会统一初始化所有 DAO）
   * @param context Ability context
   */
  public async init(context: common.Context | null): Promise<void> {
    await this.memoService.init(context);
  }

  /**
   * 加载首页完整数据（并行拉取全部六类数据）
   * @returns 首页完整数据
   */
  public async loadHomeData(): Promise<HomeData> {
    hilog.info(DOMAIN, TAG, 'loadHomeData: 开始并行加载');
    const results = await Promise.all([
      this.loadQuote(),
      this.fetchLatestMemo(),
      this.fetchRecentMemo(),
      this.fetchStats(),
      this.fetchAvailableMonths(),
      this.loadRandomMemo()
    ]);
    const data: HomeData = {
      quote: results[0],
      latestMemo: results[1],
      recentMemo: results[2],
      stats: results[3],
      availableMonths: results[4],
      randomMemo: results[5]
    };
    hilog.info(DOMAIN, TAG, 'loadHomeData: 并行加载完成');
    return data;
  }

  /**
   * 加载首页展示数据（不刷新名言与随机知识）
   * @returns 首页展示数据子集
   */
  public async loadDisplayData(): Promise<HomeDisplayData> {
    hilog.info(DOMAIN, TAG, 'loadDisplayData: 开始并行加载展示数据');
    const results = await Promise.all([
      this.fetchLatestMemo(),
      this.fetchRecentMemo(),
      this.fetchStats(),
      this.fetchAvailableMonths()
    ]);
    const data: HomeDisplayData = {
      latestMemo: results[0],
      recentMemo: results[1],
      stats: results[2],
      availableMonths: results[3]
    };
    hilog.info(DOMAIN, TAG, 'loadDisplayData: 展示数据加载完成');
    return data;
  }

  /**
   * 加载随机名言（失败时返回默认名言）
   * @returns 名言对象
   */
  public async loadQuote(): Promise<Quote> {
    hilog.info(DOMAIN, TAG, 'loadQuote: 开始');
    try {
      const quote = await this.quoteService.getRandomQuote();
      hilog.info(DOMAIN, TAG, 'loadQuote: 成功，content=%{public}s', quote.content.substring(0, 20));
      return quote;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'loadQuote failed: %{public}s', msg);
      return new Quote(0, '生活不是缺少美，而是缺少发现美的眼睛。', '');
    }
  }

  /**
   * 加载随机心理学知识（随机一条笔记）
   * @returns 随机笔记，无数据时返回 null
   */
  public async loadRandomMemo(): Promise<Memo | null> {
    hilog.info(DOMAIN, TAG, 'loadRandomMemo: 开始');
    try {
      const memo = await this.memoService.getRandomMemo();
      hilog.info(DOMAIN, TAG, 'loadRandomMemo: 结果 id=%{public}d, title=%{public}s',
        memo ? memo.id : -1, memo ? memo.title : '无数据');
      return memo;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'loadRandomMemo failed: %{public}s', msg);
      return null;
    }
  }

  /**
   * 获取最新笔记
   * 按创建时间倒序取第 1 条
   * @returns 最新笔记，无数据时返回 null
   */
  private async fetchLatestMemo(): Promise<Memo | null> {
    hilog.info(DOMAIN, TAG, 'fetchLatestMemo: 开始');
    try {
      const memo = await this.memoService.getLatestMemo();
      hilog.info(DOMAIN, TAG, 'fetchLatestMemo: 结果 id=%{public}d, title=%{public}s', memo ? memo.id : -1,
        memo ? memo.title : '无数据');
      return memo;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'fetchLatestMemo failed: %{public}s', msg);
      return null;
    }
  }

  /**
   * 获取最近查看的笔记
   * 按 lastViewTime 倒序取第 1 条
   * @returns 最近查看的笔记，无数据时返回 null
   */
  private async fetchRecentMemo(): Promise<Memo | null> {
    hilog.info(DOMAIN, TAG, 'fetchRecentMemo: 开始');
    try {
      const memo = await this.memoService.getRecentlyViewedMemo();
      hilog.info(DOMAIN, TAG, 'fetchRecentMemo: 结果 id=%{public}d, title=%{public}s, lastViewTime=%{public}s',
        memo ? memo.id : -1, memo ? memo.title : '无数据', memo ? String(memo.lastViewTime) : '-1');
      return memo;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'fetchRecentMemo failed: %{public}s', msg);
      return null;
    }
  }

  /**
   * 获取统计数据
   * 并行拉取总笔记数、本周新增、连续打卡天数
   * @returns 统计数据对象
   */
  private async fetchStats(): Promise<StatsData> {
    hilog.info(DOMAIN, TAG, 'fetchStats: 开始');
    try {
      const results = await Promise.all([
        this.memoService.getTotalNotesCount(),
        this.memoService.getWeeklyNewCount(),
        this.memoService.getConsecutiveCheckinDays()
      ]);
      const stats: StatsData = { totalNotes: results[0], weeklyNew: results[1], consecutiveDays: results[2] };
      hilog.info(DOMAIN, TAG,
        'fetchStats: 完成 totalNotes=%{public}d, weeklyNew=%{public}d, consecutiveDays=%{public}d',
        stats.totalNotes, stats.weeklyNew, stats.consecutiveDays);
      return stats;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'fetchStats failed: %{public}s', msg);
      return { totalNotes: 0, weeklyNew: 0, consecutiveDays: 0 };
    }
  }

  /**
   * 加载有笔记数据的月份列表
   * 透传 MemoService 查询，按年月去重，按时间正序排列
   * @returns 月份列表，无数据时返回空数组
   */
  private async fetchAvailableMonths(): Promise<MonthData[]> {
    hilog.info(DOMAIN, TAG, 'fetchAvailableMonths: 开始');
    try {
      const months = await this.memoService.getAvailableMonthsWithData();
      hilog.info(DOMAIN, TAG, 'fetchAvailableMonths: 数量=%{public}d', months.length);
      return months;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'fetchAvailableMonths failed: %{public}s', msg);
      return [];
    }
  }
}
