/**
 * MemoService — 笔记业务逻辑服务
 * 职责：CRUD + 首页聚合 + 状态通知
 */

import { MemoDAO } from '../data/database/MemoDAO';
import { StatsDAO } from '../data/database/StatsDAO';
import { QuoteDAO } from '../data/database/QuoteDAO';
import { Memo, HomePageData, MonthData } from '../data/model/DataModel';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { appStateManager } from '../utils/AppStateManager';
import { OperationType } from '../store/types';

const DOMAIN = 0x0000;
const TAG = 'MemoService';

/**
 * 笔记服务类
 * 职责：笔记业务逻辑，聚合 DAO 层操作
 */
export class MemoService {
  private static instance: MemoService;
  private memoDAO: MemoDAO;
  private statsDAO: StatsDAO;

  private constructor() {
    this.memoDAO = MemoDAO.getInstance();
    this.statsDAO = StatsDAO.getInstance();
  }

  public static getInstance(): MemoService {
    if (!MemoService.instance) {
      MemoService.instance = new MemoService();
    }
    return MemoService.instance;
  }

  public async init(context: common.Context | null): Promise<void> {
    try {
      // 统一初始化所有 DAO（共享同一数据库文件，getRdbStore 同库名返回共享实例）
      // 说明：quotes 操作已拆至 QuoteDAO，统计聚合已拆至 StatsDAO
      // 注意：必须串行初始化。若并发初始化，多个 DAO 会同时检测到空库并各自注入一条种子日记，导致欢迎数据重复
      await this.memoDAO.init(context);
      await this.statsDAO.init(context);
      await QuoteDAO.getInstance().init(context);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'init failed: %{public}s', String(error));
      throw new Error(String(error));
    }
  }

  // ==================== CRUD ====================

  /**
   * 插入一条新笔记
   * 插入成功后发送 CREATE 状态通知
   * @param title 标题
   * @param summary 摘要
   * @param content 正文
   * @param recordDate 记录日期时间戳
   * @param cardColor 卡片颜色
   * @returns 新笔记 ID，插入失败返回 -1
   */
  public async insertMemo(title: string, summary: string, content: string, recordDate: number,
    cardColor: string): Promise<number> {
    try {
      const id = await this.memoDAO.insertMemo({
        title,
        summary,
        content,
        recordDate,
        cardColor
      });
      hilog.info(DOMAIN, TAG, '【RLS】[服务层] insertMemo: id=%{public}d', id);
      if (id > 0) {
        appStateManager.recordOperation(OperationType.CREATE, id);
      }
      return id;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'insertMemo failed: %{public}s', String(error));
      return -1;
    }
  }

  public async updateMemo(id: number, title: string, summary: string, content: string, recordDate: number,
    cardColor: string): Promise<boolean> {
    try {
      const result = await this.memoDAO.updateMemo(id, {
        title,
        summary,
        content,
        recordDate,
        cardColor
      });
      hilog.info(DOMAIN, TAG, 'updateMemo: id=%{public}d, result=%{public}d', id, result);
      if (result > 0) {
        appStateManager.recordOperation(OperationType.UPDATE, id);
      }
      return result > 0;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'updateMemo failed: %{public}s', String(error));
      return false;
    }
  }

  /**
   * 删除笔记
   * 删除成功后发送 DELETE 状态通知
   * @param memoId 笔记 ID
   * @returns 是否删除成功
   */
  public async deleteMemo(memoId: number): Promise<boolean> {
    try {
      const result = await this.memoDAO.deleteMemo(memoId);
      if (result > 0) {
        appStateManager.recordOperation(OperationType.DELETE, memoId);
      }
      return result > 0;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'deleteMemo failed: %{public}s', String(error));
      return false;
    }
  }

  public async getMemoById(id: number): Promise<Memo | null> {
    try {
      return await this.memoDAO.getMemoById(id);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getMemoById failed: %{public}s', String(error));
      return null;
    }
  }

  /**
   * 根据标题+记录日期+内容查找笔记
   * 用于导入时检测重复
   * @param title 标题
   * @param recordDate 记录日期时间戳
   * @param content 正文
   * @returns 匹配的笔记对象，不存在时返回 null
   */
  public async findMemoByTitleDateContent(title: string, recordDate: number, content: string): Promise<Memo | null> {
    try {
      return await this.memoDAO.findMemoByTitleDateContent(title, recordDate, content);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'findMemoByTitleDateContent failed: %{public}s', String(error));
      return null;
    }
  }

  public async getAllMemos(): Promise<Memo[]> {
    try {
      return await this.memoDAO.getAllMemos();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getAllMemos failed: %{public}s', String(error));
      return [];
    }
  }

  // ==================== 首页 ====================

  public async getLatestMemo(): Promise<Memo | null> {
    try {
      return await this.memoDAO.getLatestMemo();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getLatestMemo failed: %{public}s', String(error));
      return null;
    }
  }

  /**
   * 获取最近查看笔记
   * 按 lastViewTime 倒序排列，返回第一条
   * @returns 最近查看笔记，无数据时返回 null
   */
  public async getRecentlyViewedMemo(): Promise<Memo | null> {
    try {
      return await this.memoDAO.getRecentlyViewedMemo();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getRecentlyViewedMemo failed: %{public}s', String(error));
      return null;
    }
  }

  public async getHomePageData(): Promise<HomePageData> {
    try {
      const latestPromise = this.memoDAO.getLatestMemo();
      const recentPromise = this.memoDAO.getRecentlyViewedMemo();
      const latest = await latestPromise;
      const recent = await recentPromise;
      return { latestMemo: latest, recentlyViewedMemo: recent };
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getHomePageData failed: %{public}s', String(error));
      return { latestMemo: null, recentlyViewedMemo: null };
    }
  }

  // ==================== 访问时间 ====================

  /**
   * 更新笔记的最后查看时间
   * 透传 DAO 更新操作
   * @param memoId 笔记 ID
   */
  public async updateLastViewTime(memoId: number): Promise<void> {
    try {
      await this.memoDAO.updateLastViewTime(memoId);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'updateLastViewTime failed: %{public}s', String(error));
    }
  }

  // ==================== 按年份查询（转发，供 ExportImportService 使用） ====================

  public async getMemosByYear(year: number): Promise<Memo[]> {
    try {
      return await this.memoDAO.getMemosByYear(year, true);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getMemosByYear failed: %{public}s', String(error));
      return [];
    }
  }

  // ==================== 统计数据 ====================

  public async getTotalNotesCount(): Promise<number> {
    try {
      return await this.statsDAO.getTotalNotesCount();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getTotalNotesCount failed: %{public}s', String(error));
      return 0;
    }
  }

  public async getWeeklyNewCount(): Promise<number> {
    try {
      return await this.statsDAO.getWeeklyNewCount();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getWeeklyNewCount failed: %{public}s', String(error));
      return 0;
    }
  }

  /**
   * 计算连续打卡天数
   * 透传 DAO 查询，从今天开始往前遍历，遇到断签立即停止
   * @returns 连续打卡天数，无记录时返回 0
   */
  public async getConsecutiveCheckinDays(): Promise<number> {
    try {
      return await this.statsDAO.getConsecutiveCheckinDays();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getConsecutiveCheckinDays failed: %{public}s', String(error));
      return 0;
    }
  }

  // ==================== 日历热力图 ====================

  /**
   * 获取某月每日创建笔记数
   * 透传 StatsDAO 查询，按 createTime 归日
   * @param year 年份
   * @param month 月份（1-12）
   * @returns day -> count 映射
   */
  public async getMonthDayCountsByCreateTime(year: number, month: number): Promise<Map<number, number>> {
    try {
      return await this.statsDAO.getMonthDayCountsByCreateTime(year, month);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getMonthDayCountsByCreateTime failed: %{public}s', String(error));
      return new Map<number, number>();
    }
  }

  /**
   * 获取有笔记数据的月份列表
   * 透传 StatsDAO 查询，按年月去重，按时间正序排列
   * @returns 月份列表，无数据时返回空数组
   */
  public async getAvailableMonthsWithData(): Promise<MonthData[]> {
    try {
      return await this.statsDAO.getAvailableMonthsWithData();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getAvailableMonthsWithData failed: %{public}s', String(error));
      return [];
    }
  }

  // ==================== 随机心理学知识 ====================

  /**
   * 随机获取一条笔记
   * 透传 DAO 查询，用于心理学知识展示
   * @returns 随机笔记，无数据时返回 null
   */
  public async getRandomMemo(): Promise<Memo | null> {
    try {
      return await this.memoDAO.getRandomMemo();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getRandomMemo failed: %{public}s', String(error));
      return null;
    }
  }
}
