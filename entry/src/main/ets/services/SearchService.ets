/**
 * SearchService — 搜索服务
 * 职责：搜索执行 + 搜索缓存 + 搜索历史管理
 *
 * 使用方：SearchComponent（搜索组件）、SearchPage（搜索页面）
 * 初始化：由 SearchPage 调用 init()，传入 Ability context
 * 缓存策略：内存缓存最近10条搜索结果，搜索历史持久化到 SettingDAO
 */

import { Memo } from '../data/model/DataModel';
import { MemoDAO } from '../data/database/MemoDAO';
import { SettingDAO } from '../data/database/SettingDAO';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const DOMAIN = 0x0000;
const TAG = 'SearchService';

export class SearchService {
  private static instance: SearchService;
  private memoDAO: MemoDAO;
  private settingDAO: SettingDAO;
  private searchCache: Map<string, Memo[]> = new Map();
  private readonly MAX_CACHE_SIZE: number = 10;
  private readonly MAX_HISTORY_SIZE: number = 10;
  private isInitialized: boolean = false;
  private initPromise: Promise<void> | null = null;

  private constructor() {
    this.memoDAO = MemoDAO.getInstance();
    this.settingDAO = SettingDAO.getInstance();
  }

  public static getInstance(): SearchService {
    if (!SearchService.instance) {
      SearchService.instance = new SearchService();
    }
    return SearchService.instance;
  }

  public async init(context: common.Context): Promise<void> {
    if (!this.isInitialized) {
      if (!this.initPromise) {
        this.initPromise = this.memoDAO.init(context).then(() => {
          this.isInitialized = true;
          hilog.info(DOMAIN, TAG, 'SearchService initialized');
        });
      }
      await this.initPromise;
    }
  }

  /**
   * 确保服务已初始化
   * 在访问数据库前调用，等待 init 完成
   */
  private async ensureReady(): Promise<void> {
    if (this.initPromise) {
      await this.initPromise;
    }
  }

  public async searchMemos(keyword: string): Promise<Memo[]> {
    const processedKeyword = keyword.trim().toLowerCase();
    if (processedKeyword.length === 0) {
      return [];
    }

    try {
      if (this.searchCache.has(processedKeyword)) {
        return this.searchCache.get(processedKeyword) || [];
      }

      const results = await this.memoDAO.searchMemos(processedKeyword);
      this.updateSearchCache(processedKeyword, results);
      return results;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'searchMemos failed: %{public}s', String(error));
      return [];
    }
  }

  /**
   * 更新搜索缓存
   * 缓存满时采用 FIFO 策略淘汰最早的关键词
   * @param keyword 搜索关键词
   * @param results 搜索结果
   */
  private updateSearchCache(keyword: string, results: Memo[]): void {
    if (this.searchCache.size >= this.MAX_CACHE_SIZE) {
      const keysArray: string[] = [];
      this.searchCache.forEach((_value: Memo[], key: string) => {
        keysArray.push(key);
      });
      if (keysArray.length > 0) {
        this.searchCache.delete(keysArray[0]);
      }
    }
    this.searchCache.set(keyword, results);
  }

  public async addSearchHistory(keyword: string): Promise<void> {
    const trimmed = keyword.trim();
    if (trimmed.length === 0) {
      return;
    }
    try {
      await this.ensureReady();
      const history = await this.loadSearchHistory();
      const filtered = history.filter(item => item !== trimmed);
      filtered.unshift(trimmed);
      const capped = filtered.slice(0, this.MAX_HISTORY_SIZE);
      await this.settingDAO.saveJSONSetting('searchHistory', capped);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'addSearchHistory failed: %{public}s', String(error));
    }
  }

  public async loadSearchHistory(): Promise<string[]> {
    try {
      await this.ensureReady();
      return await this.settingDAO.getJSONSetting<string[]>('searchHistory', []);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'loadSearchHistory failed: %{public}s', String(error));
      return [];
    }
  }

  public async clearSearchHistory(): Promise<void> {
    try {
      await this.ensureReady();
      await this.settingDAO.saveJSONSetting('searchHistory', []);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'clearSearchHistory failed: %{public}s', String(error));
    }
  }

  /**
   * 删除指定搜索历史
   * 过滤后重新写入数据库
   * @param keyword 要删除的搜索关键词
   */
  public async deleteSearchHistory(keyword: string): Promise<void> {
    const trimmed = keyword.trim();
    if (trimmed.length === 0) {
      return;
    }
    try {
      await this.ensureReady();
      // 1. 先把目前的搜索历史从数据库里读出来
      const history = await this.loadSearchHistory();

      // 2. 过滤掉要删除的那个关键词
      const newHistory = history.filter(item => item !== trimmed);

      // 3. 把过滤后的新数组重新写回数据库
      await this.settingDAO.saveJSONSetting('searchHistory', newHistory);

      hilog.info(DOMAIN, TAG, 'deleteSearchHistory success: %{public}s', trimmed);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'deleteSearchHistory failed: %{public}s', String(error));
    }
  }

  // ==========================================

  /**
   * 清空搜索缓存
   * 在数据变更时调用，确保搜索结果与数据库一致
   */
  public clearCache(): void {
    this.searchCache.clear();
    hilog.info(DOMAIN, TAG, 'clearCache');
  }
}
