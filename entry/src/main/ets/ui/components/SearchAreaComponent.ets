/**
 * SearchAreaComponent — 搜索区域组件（搜索栏 + 结果/历史页）
 * 功能：自持全部搜索状态与逻辑（防抖、搜索历史、结果渲染）
 * 布局：搜索栏常驻（50vp）；搜索激活时本组件占满剩余空间并显示结果/历史页，
 *       未激活时仅占搜索栏高度，由页面决定下方内容区
 */

import CommonConstants from '../../constants/CommonConstants';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { Memo } from '../../data/model/DataModel';
import { SearchService } from '../../services/SearchService';
import { SearchComponent } from './SearchComponent';
import { SearchResultsView } from './SearchResultsView';

const DOMAIN = 0x0000;
const TAG = 'SearchAreaComponent';

@Component
export struct SearchAreaComponent {
  /** 搜索退出触发器（由 MainPage 驱动，切换 Tab 时触发退出搜索） */
  @Prop @Watch('onSearchExitTriggerChanged') searchExitTrigger: number = 0;
  /** 搜索激活状态变化回调（首页用于隐藏悬浮按钮、切换内容区） */
  onSearchActiveChange: (active: boolean) => void = (active: boolean): void => {
  };
  // 搜索状态（本组件为唯一逻辑持有者）
  /** 是否显示搜索结果/历史页 */
  @State @Watch('onShowResultsChanged') showSearchResults: boolean = false;
  /** 当前搜索关键词 */
  @State searchText: string = '';
  /** 搜索结果列表 */
  @State searchResults: Memo[] = [];
  /** 搜索中加载状态 */
  @State isSearching: boolean = false;
  /** 搜索历史列表（内存缓存） */
  @State searchHistory: string[] = [];
  /** 搜索服务单例 */
  private searchService: SearchService = SearchService.getInstance();
  /** 防抖定时器 */
  private debounceTimer: number = -1;
  /** 搜索历史最大条数 */
  private readonly MAX_HISTORY_SIZE: number = 10;
  /** 应用上下文 */
  private context: common.Context | null = null;

  /**
   * 组件出现时触发
   * 初始化搜索服务，加载搜索历史
   */
  aboutToAppear() {
    this.context = getContext(this) as common.Context;
    if (this.context) {
      this.searchService.init(this.context).then(() => {
        hilog.info(DOMAIN, TAG, 'searchService init completed');
        this.loadSearchHistory();
      }).catch((error: Error) => {
        hilog.error(DOMAIN, TAG, 'searchService init failed: %{public}s', String(error));
      });
    }
  }

  /**
   * 监听 showSearchResults 状态变化
   * 状态变化时回调 HomePage，通知搜索区域激活状态
   */
  private onShowResultsChanged() {
    this.onSearchActiveChange(this.showSearchResults);
  }

  /**
   * 监听搜索退出触发器
   * MainPage 触发退出搜索时，调用 exitSearch
   */
  private onSearchExitTriggerChanged() {
    if (this.searchExitTrigger > 0) {
      hilog.info(DOMAIN, TAG, 'onSearchExitTriggerChanged: 触发搜索退出, searchExitTrigger=%{public}d',
        this.searchExitTrigger);
      this.exitSearch();
    }
  }

  /**
   * 加载搜索历史
   */
  private async loadSearchHistory() {
    try {
      this.searchHistory = await this.searchService.loadSearchHistory();
      hilog.info(DOMAIN, TAG, '[SEARCH] loadSearchHistory: 加载到 %{public}d 条历史', this.searchHistory.length);
    } catch (error) {
      hilog.error(DOMAIN, TAG, '[SEARCH] loadSearchHistory failed: %{public}s', String(error));
    }
  }

  /**
   * 搜索框输入变化
   * 功能：文本为空时展示搜索历史页；非空时防抖后执行搜索
   */
  private onSearchTextChange(value: string) {
    this.searchText = value;
    hilog.info(DOMAIN, TAG, '[SEARCH] onSearchTextChange: value=%{public}s, showSearchResults=%{public}s',
      value, String(this.showSearchResults));

    if (this.debounceTimer !== -1) {
      clearTimeout(this.debounceTimer);
    }

    if (value.trim().length === 0) {
      this.showSearchResults = true;
      this.searchResults = [];
      this.isSearching = false;
      return;
    }

    this.showSearchResults = true;
    this.isSearching = true;

    this.debounceTimer = setTimeout(() => {
      this.executeSearch(value);
    }, 300);
  }

  /**
   * 执行搜索
   * 功能：调用搜索服务（内部含缓存），结果写入共享状态
   */
  private async executeSearch(keyword: string) {
    const processedKeyword = keyword.trim().toLowerCase();
    hilog.info(DOMAIN, TAG, '[SEARCH] executeSearch: 开始，keyword=%{public}s', processedKeyword);
    try {
      const results = await this.searchService.searchMemos(processedKeyword);
      this.searchResults = results;
      hilog.info(DOMAIN, TAG, '[SEARCH] executeSearch: 返回 %{public}d 条结果', results.length);

      if (processedKeyword.length > 0) {
        this.addToSearchHistory(processedKeyword);
      }
    } catch (error) {
      this.searchResults = [];
      hilog.error(DOMAIN, TAG, '[SEARCH] executeSearch failed: %{public}s', String(error));
    } finally {
      this.isSearching = false;
    }
  }

  /**
   * 添加搜索历史（内存 + 持久化）
   */
  private async addToSearchHistory(keyword: string) {
    this.searchHistory = this.searchHistory.filter(item => item !== keyword);
    this.searchHistory.unshift(keyword);
    if (this.searchHistory.length > this.MAX_HISTORY_SIZE) {
      this.searchHistory = this.searchHistory.slice(0, this.MAX_HISTORY_SIZE);
    }
    await this.searchService.addSearchHistory(keyword);
  }

  /**
   * 清除全部搜索历史
   */
  private async clearSearchHistory() {
    this.searchHistory = [];
    await this.searchService.clearSearchHistory();
  }

  /**
   * 删除单条搜索历史
   * 从内存和持久化存储中移除指定关键词
   * @param keyword 要删除的搜索关键词
   */
  private deleteSearchHistoryItem(keyword: string) {
    this.searchHistory = this.searchHistory.filter(item => item !== keyword);
    this.searchService.deleteSearchHistory(keyword);
  }

  /**
   * 点击搜索历史关键词：回填输入框并触发搜索
   */
  private selectFromHistory(keyword: string) {
    this.searchText = keyword;
    this.onSearchTextChange(keyword);
  }

  /**
   * 清除当前搜索关键词
   * 功能：清空文本与结果，留在搜索页展示搜索历史
   */
  private clearSearch() {
    hilog.info(DOMAIN, TAG, '[SEARCH] clearSearch: 清除搜索');
    this.searchText = '';
    this.showSearchResults = true;
    this.searchResults = [];
    if (this.debounceTimer !== -1) {
      clearTimeout(this.debounceTimer);
    }
  }

  /**
   * 退出搜索
   * 功能：清空搜索状态，隐藏搜索页，回到首页
   */
  private exitSearch() {
    hilog.info(DOMAIN, TAG, '[SEARCH] exitSearch: 退出搜索');
    this.searchText = '';
    this.showSearchResults = false;
    this.searchResults = [];
    if (this.debounceTimer !== -1) {
      clearTimeout(this.debounceTimer);
    }
  }

  /**
   * 组件构建
   * 渲染搜索栏和搜索结果/历史页
   * 搜索激活时显示结果/历史，未激活时仅显示搜索栏
   */
  build() {
    Column() {
      // ==================== 搜索框区域（常驻） ====================
      Row() {
        SearchComponent({
          searchText: this.searchText,
          isSearching: this.isSearching,
          onTextChange: (value: string): void => {
            this.onSearchTextChange(value);
          },
          onClearSearch: (): void => {
            this.clearSearch();
          }
        })
          .layoutWeight(1);
      }
      .width('100%')
      .height(50)
      .backgroundColor(CommonConstants.THEME_COLOR)
      .alignItems(VerticalAlign.Center)

      // ==================== 搜索页（搜索结果 / 搜索历史） ====================
      // 说明：搜索激活时覆盖内容区，首页内容在退出搜索后重建
      if (this.showSearchResults) {
        SearchResultsView({
          searchText: this.searchText,
          searchResults: this.searchResults,
          isSearching: this.isSearching,
          searchHistory: this.searchHistory,
          onExitSearch: (): void => {
            this.exitSearch();
          },
          onClearHistory: (): void => {
            this.clearSearchHistory();
          },
          onDeleteHistoryItem: (keyword: string): void => {
            this.deleteSearchHistoryItem(keyword);
          },
          onSelectHistory: (keyword: string): void => {
            this.selectFromHistory(keyword);
          }
        })
          .width('100%')
          .layoutWeight(1)
      }
    }
    .width('100%')
    // 搜索激活时占满剩余空间，未激活时仅占搜索栏高度
    .layoutWeight(this.showSearchResults ? 1 : 0)
  }
}
