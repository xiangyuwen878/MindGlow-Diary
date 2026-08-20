/**
 * CategoryService — 分类浏览服务
 * 职责：按年份/月份查询 + 年月统计 + 缓存管理
 */

import { MemoDAO } from '../data/database/MemoDAO';
import { Memo, YearCount, MonthCount } from '../data/model/DataModel';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { appStateManager } from '../utils/AppStateManager';
import { OperationType } from '../store/types';

const DOMAIN = 0x0000;
const TAG = 'CategoryService';

export class CategoryService {
  private static instance: CategoryService;
  private memoDAO: MemoDAO;
  private yearCache: YearCount[] | null = null;
  private monthCache: Map<number, MonthCount[]> = new Map();
  private isInitialized: boolean = false;

  private constructor() {
    this.memoDAO = MemoDAO.getInstance();
    appStateManager.on('dataChanged', (data) => {
      if (data && (data.operation === OperationType.CREATE ||
        data.operation === OperationType.UPDATE ||
        data.operation === OperationType.DELETE ||
        data.operation === OperationType.IMPORT)) {
        this.clearCache();
      }
    });
  }

  public static getInstance(): CategoryService {
    if (!CategoryService.instance) {
      CategoryService.instance = new CategoryService();
    }
    return CategoryService.instance;
  }

  /**
   * 初始化服务
   * 初始化底层 MemoDAO 数据库连接，仅执行一次
   * @param context Ability context，用于获取数据库路径
   */
  public async init(context: common.Context | null): Promise<void> {
    if (!this.isInitialized) {
      hilog.info(DOMAIN, TAG, 'init: starting database initialization');
      await this.memoDAO.init(context);
      this.isInitialized = true;
      hilog.info(DOMAIN, TAG, 'CategoryService initialized');
    } else {
      hilog.info(DOMAIN, TAG, 'init: already initialized, skipping');
    }
  }

  public async getYearsWithCount(): Promise<YearCount[]> {
    if (this.yearCache !== null) {
      hilog.info(DOMAIN, TAG, 'getYearsWithCount: returning cached data, count=%{public}d', this.yearCache.length);
      return this.yearCache;
    }
    try {
      this.yearCache = await this.memoDAO.getYearsWithCount();
      hilog.info(DOMAIN, TAG, 'getYearsWithCount: loaded from DB, count=%{public}d', (this.yearCache || []).length);
      return this.yearCache || [];
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getYearsWithCount failed: %{public}s', String(error));
      return [];
    }
  }

  public async getMonthsWithCount(year: number): Promise<MonthCount[]> {
    if (this.monthCache.has(year)) {
      return this.monthCache.get(year) || [];
    }
    try {
      const months = await this.memoDAO.getMonthsWithCount(year);
      this.monthCache.set(year, months);
      return months;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getMonthsWithCount failed: %{public}s', String(error));
      return [];
    }
  }

  public async getMemosByYear(year: number, ascending: boolean): Promise<Memo[]> {
    try {
      return await this.memoDAO.getMemosByYear(year, ascending);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getMemosByYear failed: %{public}s', String(error));
      return [];
    }
  }

  /**
   * 按年月查询笔记列表
   * 直接透传 DAO 查询，不带缓存
   * @param year 年份（如 2026）
   * @param month 月份（1-12）
   * @param ascending 排序方向，true 为正序（旧→新），false 为倒序（新→旧）
   * @returns 该月份的笔记列表
   */
  public async getMemosByYearMonth(year: number, month: number, ascending: boolean): Promise<Memo[]> {
    try {
      return await this.memoDAO.getMemosByYearMonth(year, month, ascending);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getMemosByYearMonth failed: %{public}s', String(error));
      return [];
    }
  }

  private clearCache(): void {
    this.yearCache = null;
    this.monthCache.clear();
    hilog.info(DOMAIN, TAG, 'clearCache');
  }
}
