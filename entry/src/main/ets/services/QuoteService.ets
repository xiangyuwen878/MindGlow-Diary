/**
 * 名言服务类
 * 功能：提供名言相关的业务逻辑服务
 * 用途：用于获取随机名言，支持应用的名言展示功能
 */

// ============================================
// 模块导入区域
// ============================================

import { Quote } from '../data/model/DataModel';
import { QuoteDAO } from '../data/database/QuoteDAO';
import { hilog } from '@kit.PerformanceAnalysisKit';

// ============================================
// 常量定义区域
// ============================================

// 日志域标识，用于区分不同模块的日志
const DOMAIN = 0x0000;
// 日志标签，标识当前服务类
const TAG = 'QuoteService';

// ============================================
// 名言服务类定义区域
// ============================================

/**
 * 名言服务类
 * 功能：提供名言相关的业务逻辑
 */
export class QuoteService {
  /** 单例实例 */
  private static instance: QuoteService;
  /** 名言DAO实例 */
  private quoteDAO: QuoteDAO;

  /**
   * 构造方法
   * 功能：初始化服务
   */
  private constructor() {
    this.quoteDAO = QuoteDAO.getInstance();
  }

  /**
   * 获取单例实例
   * 功能：确保服务只有一个实例
   * @returns 单例实例
   */
  public static getInstance(): QuoteService {
    if (!QuoteService.instance) {
      QuoteService.instance = new QuoteService();
    }
    return QuoteService.instance;
  }

  /**
   * 获取随机名言
   * 功能：从数据库中获取随机名言，如果失败则返回默认名言
   * @returns 名言对象
   */
  public async getRandomQuote(): Promise<Quote> {
    try {
      const quote = await this.quoteDAO.getRandomQuote();
      if (quote) {
        return quote;
      } else {
        return new Quote(0, '生活不是缺少美，而是缺少发现美的眼睛。', '罗丹');
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getRandomQuote failed: %{public}s', String(error));
      return new Quote(0, '生活不是缺少美，而是缺少发现美的眼睛。', '罗丹');
    }
  }

  /**
   * 获取所有名言列表
   * 透传 DAO 查询，按创建时间排序
   * @param sortAsc 排序方向，true 为正序（旧→新），false 为倒序（新→旧）
   * @returns 名言列表，无数据时返回空数组
   */
  public async getAllQuotes(sortAsc: boolean = true): Promise<Quote[]> {
    try {
      return await this.quoteDAO.getAllQuotes(sortAsc);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getAllQuotes failed: %{public}s', String(error));
      return [];
    }
  }

  public async getQuoteById(id: number): Promise<Quote | null> {
    try {
      return await this.quoteDAO.getQuoteById(id);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getQuoteById failed: %{public}s', String(error));
      return null;
    }
  }

  public async insertQuote(content: string, author: string): Promise<number> {
    try {
      return await this.quoteDAO.insertQuote(content, author);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'insertQuote failed: %{public}s', String(error));
      return -1;
    }
  }

  public async updateQuote(id: number, content: string, author: string): Promise<boolean> {
    try {
      const result = await this.quoteDAO.updateQuote(id, content, author);
      return result > 0;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'updateQuote failed: %{public}s', String(error));
      return false;
    }
  }

  public async deleteQuote(id: number): Promise<boolean> {
    try {
      const result = await this.quoteDAO.deleteQuote(id);
      return result > 0;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'deleteQuote failed: %{public}s', String(error));
      return false;
    }
  }

  /**
   * 根据内容判断名言是否已存在
   * 透传 DAO 查询，用于导入时去重
   * @param content 名言内容
   * @returns true 表示已存在
   */
  public async quoteExistsByContent(content: string): Promise<boolean> {
    try {
      return await this.quoteDAO.quoteExistsByContent(content);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'quoteExistsByContent failed: %{public}s', String(error));
      return false;
    }
  }
}
