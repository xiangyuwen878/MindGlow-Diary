/**
 * StatsDAO — 统计数据访问对象
 * 职责：memo_data 表上的统计聚合查询（看板统计、日历热力图），不含业务逻辑、不含缓存
 *
 * 使用方：MemoService、HomeService
 * 初始化：由 MemoService.init() 统一初始化（三个 DAO 共享同一数据库文件）
 */

import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { MonthData } from '../model/DataModel';
import { DateUtils } from '../../utils/DateUtils';
import {
  DatabaseHelper, DB_NAME, TABLE_MEMO, COLUMN_CREATE_TIME
} from './DatabaseHelper';

const DOMAIN = 0x0000;
const TAG = 'StatsDAO';

/**
 * 统计数据访问对象
 * 职责：memo_data 表上的统计聚合查询，单例模式
 */
export class StatsDAO {
  private static instance: StatsDAO;
  private rdbStore: relationalStore.RdbStore | null = null;
  private initPromise: Promise<void> | null = null;

  private constructor() {
  }

  static getInstance(): StatsDAO {
    if (!StatsDAO.instance) {
      StatsDAO.instance = new StatsDAO();
    }
    return StatsDAO.instance;
  }

  /**
   * 初始化数据库连接
   * 支持并发安全：多次调用只初始化一次，10 秒超时保护
   * @param context Ability context，用于获取数据库路径
   */
  async init(context: common.Context | null): Promise<void> {
    if (this.rdbStore !== null) {
      return;
    }
    if (this.initPromise !== null) {
      return this.initPromise;
    }

    this.initPromise = Promise.race([
      this.openDatabase(context),
      new Promise<never>((_, reject) => {
        setTimeout(() => reject(new Error('数据库初始化超时')), 10000);
      })
    ])
      .then(() => {
        hilog.info(DOMAIN, TAG, 'init: database opened');
      })
      .catch((error: Error) => {
        this.rdbStore = null;
        this.initPromise = null;
        hilog.error(DOMAIN, TAG, 'init failed: %{public}s', error.message);
      });

    return this.initPromise;
  }

  /**
   * 打开数据库连接
   * 通过 DatabaseHelper 获取 rdbStore 实例
   * @param context Ability context，用于获取数据库路径
   */
  private async openDatabase(context: common.Context | null): Promise<void> {
    try {
      if (!context) {
        throw new Error('context is null');
      }
      const helper = new DatabaseHelper(context);
      this.rdbStore = await helper.getRdbStore({
        name: DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      });
    } catch (e) {
      this.rdbStore = null;
      this.initPromise = null;
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'openDatabase failed: %{public}s', msg);
      throw e instanceof Error ? e : new Error(msg);
    }
  }

  // ==================== 统计数据 ====================

  async getTotalNotesCount(): Promise<number> {
    hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getTotalNotesCount 被调用');
    const count = await this.getNotesCountInternal();
    hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getTotalNotesCount 返回: %{public}d', count);
    return count;
  }

  /**
   * 获取本周新增笔记数
   * 统计范围：本周周一 00:00:00 至当前时间
   * @returns 本周新增笔记数，读取失败返回 0
   */
  async getWeeklyNewCount(): Promise<number> {
    if (this.rdbStore === null) {
      hilog.warn(DOMAIN, TAG, '【RLS】[DAO层] getWeeklyNewCount: rdbStore is null，返回0');
      return 0;
    }
    const now = new Date();
    const dayOfWeek = now.getDay(); // 0=周日
    const monday = new Date(now);
    monday.setDate(now.getDate() - dayOfWeek + (dayOfWeek === 0 ? -6 : 1));
    monday.setHours(0, 0, 0, 0);
    const mondayStart = monday.getTime();
    const nowTime = now.getTime();

    hilog.info(DOMAIN, TAG,
      'getWeeklyNewCount: now=%{public}s, dayOfWeek=%{public}d, mondayStart=%{public}s, nowTime=%{public}s',
      now.toString(), dayOfWeek, String(mondayStart), String(nowTime));

    let rs: relationalStore.ResultSet | null = null;
    try {
      const sql =
        `SELECT COUNT(*) AS cnt FROM ${TABLE_MEMO} WHERE ${COLUMN_CREATE_TIME} >= ? AND ${COLUMN_CREATE_TIME} <= ?`;
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getWeeklyNewCount SQL: %{public}s, param1=%{public}s, param2=%{public}s',
        sql, String(mondayStart), String(nowTime));
      rs = await this.rdbStore.querySql(sql, [mondayStart.toString(), nowTime.toString()]);
      if (rs.goToFirstRow()) {
        const cnt = rs.getLong(rs.getColumnIndex('cnt'));
        hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getWeeklyNewCount 结果: cnt=%{public}d', cnt);
        return cnt;
      }
      hilog.info(DOMAIN, TAG, 'getWeeklyNewCount: 查询结果为空，返回0');
      return 0;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, '【RLS】[DAO层] getWeeklyNewCount SQL异常: %{public}s', msg);
      return 0;
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 计算连续打卡天数
   * 从今天开始往前遍历，遇到断签立即停止
   * 只按日期去重，同一天多次创建笔记只算一天
   * @returns 连续打卡天数，无记录时返回 0
   */
  async getConsecutiveCheckinDays(): Promise<number> {
    if (this.rdbStore === null) {
      hilog.warn(DOMAIN, TAG, '【RLS】[DAO层] getConsecutiveCheckinDays: rdbStore is null，返回0');
      return 0;
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      const sql = `SELECT ${COLUMN_CREATE_TIME} FROM ${TABLE_MEMO}`;
      hilog.info(DOMAIN, TAG, 'getConsecutiveCheckinDays SQL: %{public}s', sql);
      rs = await this.rdbStore.querySql(sql);
      const dateSet = new Set<string>();
      let totalRows = 0;
      if (rs.goToFirstRow()) {
        do {
          totalRows++;
          const ts = rs.getLong(rs.getColumnIndex(COLUMN_CREATE_TIME));
          const d = new Date(ts);
          const dateKey = `${d.getFullYear()}-${(d.getMonth() + 1).toString().padStart(2, '0')}-${d.getDate()
            .toString()
            .padStart(2, '0')}`;
          dateSet.add(dateKey);
        } while (rs.goToNextRow());
      }
      this.closeResultSet(rs);
      rs = null;

      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getConsecutiveCheckinDays: 总行数=%{public}d, 去重日期数=%{public}d',
        totalRows, dateSet.size);

      let consecutive = 0;
      const today = new Date();
      const todayKey = `${today.getFullYear()}-${(today.getMonth() + 1).toString().padStart(2, '0')}-${today.getDate()
        .toString()
        .padStart(2, '0')}`;
      hilog.info(DOMAIN, TAG,
        '【RLS】[DAO层] getConsecutiveCheckinDays: todayKey=%{public}s, dateSet.has(today)=%{public}s', todayKey,
        String(dateSet.has(todayKey)));

      for (let i = 0; i < 365; i++) {
        const check = new Date(today);
        check.setDate(today.getDate() - i);
        const key = `${check.getFullYear()}-${(check.getMonth() + 1).toString().padStart(2, '0')}-${check.getDate()
          .toString()
          .padStart(2, '0')}`;
        if (dateSet.has(key)) {
          consecutive++;
        } else {
          hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getConsecutiveCheckinDays: 在第 %{public}d 天断开，key=%{public}s',
            i + 1, key);
          break;
        }
      }
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getConsecutiveCheckinDays 结果: consecutive=%{public}d', consecutive);
      return consecutive;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getConsecutiveCheckinDays 异常: %{public}s', msg);
      return 0;
    } finally {
      this.closeResultSet(rs);
    }
  }

  // ==================== 日历热力图 ====================

  /**
   * 统计某月每日创建笔记数（按 createTime 归日）
   * @param year 年份
   * @param month 月份（1-12）
   * @returns day -> count 映射
   */
  async getMonthDayCountsByCreateTime(year: number, month: number): Promise<Map<number, number>> {
    const result = new Map<number, number>();
    if (this.rdbStore === null) {
      return result;
    }
    const range = DateUtils.getMonthRange(year, month);
    const sql =
      `SELECT ${COLUMN_CREATE_TIME} FROM ${TABLE_MEMO} WHERE ${COLUMN_CREATE_TIME} >= ? AND ${COLUMN_CREATE_TIME} < ?`;
    const rows = await this.queryList(sql, [range.start.toString(), range.end.toString()], (rs) => {
      const ts = rs.getLong(rs.getColumnIndex(COLUMN_CREATE_TIME));
      const d = new Date(ts);
      const day = d.getDate();
      return day;
    });
    rows.forEach((day) => {
      result.set(day, (result.get(day) || 0) + 1);
    });
    return result;
  }

  /**
   * 获取有笔记数据的月份列表（按年份、月份升序）
   * @returns 有数据的月份列表
   */
  async getAvailableMonthsWithData(): Promise<MonthData[]> {
    hilog.info(DOMAIN, TAG, '[HOME_DAO] getAvailableMonthsWithData: 开始');
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] getAvailableMonthsWithData: rdbStore is null');
      return [];
    }
    const sql = `SELECT ${COLUMN_CREATE_TIME} FROM ${TABLE_MEMO}`;
    hilog.info(DOMAIN, TAG, '[HOME_DAO] getAvailableMonthsWithData: 执行 queryList');
    const rows = await this.queryList(sql, undefined, (rs) => {
      const ts = rs.getLong(rs.getColumnIndex(COLUMN_CREATE_TIME));
      const d = new Date(ts);
      return `${d.getFullYear()}-${d.getMonth() + 1}`;
    });
    hilog.info(DOMAIN, TAG, 'getAvailableMonthsWithData: queryList 返回 %{public}d 条', rows.length);
    const monthSet = new Set<string>(rows);
    const result: MonthData[] = [];
    monthSet.forEach((key: string) => {
      const parts = key.split('-');
      const md: MonthData = { year: parseInt(parts[0]), month: parseInt(parts[1]) };
      result.push(md);
    });
    result.sort((a: MonthData, b: MonthData) => {
      if (a.year !== b.year) {
        return a.year - b.year;
      }
      return a.month - b.month;
    });
    hilog.info(DOMAIN, TAG, '[HOME_DAO] getAvailableMonthsWithData: 完成，返回 %{public}d 个月份', result.length);
    return result;
  }

  async getNotesCountInternal(): Promise<number> {
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getNotesCountInternal: rdbStore is null');
      return 0;
    }
    try {
      const sql = `SELECT COUNT(*) AS cnt FROM ${TABLE_MEMO}`;
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getNotesCountInternal SQL: %{public}s', sql);
      const count = await this.queryCount(sql);
      hilog.info(DOMAIN, TAG, 'getNotesCountInternal 结果: count=%{public}d', count);
      return count;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, '【RLS】[DAO层] getNotesCountInternal 异常: %{public}s', msg);
      return 0;
    }
  }

  // ==================== 内部辅助 ====================

  /**
   * 查询列表并映射
   * @param sql SQL 语句
   * @param params 参数列表
   * @param mapper 结果集映射函数
   * @returns 映射后的对象列表，无结果时返回空数组
   */
  private async queryList<T>(
    sql: string,
    params: string[] = [],
    mapper: (rs: relationalStore.ResultSet) => T
  ): Promise<T[]> {
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] queryList: rdbStore is null');
      return [];
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] queryList: sql=%{public}s, params=%{public}s', sql, JSON.stringify(params));
      rs = await this.rdbStore.querySql(sql, params);
      const list: T[] = [];
      if (rs.goToFirstRow()) {
        do {
          list.push(mapper(rs));
        } while (rs.goToNextRow());
      }
      hilog.info(DOMAIN, TAG, '[HOME_DAO] queryList: 返回 %{public}d 条', list.length);
      return list;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'queryList failed: %{public}s', msg);
      return [];
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 执行 COUNT 查询并返回结果
   * @param sql COUNT 查询 SQL
   * @param params 查询参数
   * @returns 计数结果，无结果或失败时返回 0
   */
  private async queryCount(sql: string, params: string[] = []): Promise<number> {
    if (this.rdbStore === null) {
      return 0;
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await this.rdbStore.querySql(sql, params);
      if (!rs.goToFirstRow()) {
        return 0;
      }
      return rs.getLong(0);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'queryCount failed: %{public}s', msg);
      return 0;
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 关闭 ResultSet
   * 忽略关闭异常，确保资源释放
   * @param rs 结果集实例
   */
  private closeResultSet(rs: relationalStore.ResultSet | null): void {
    if (rs === null) {
      return;
    }
    try {
      rs.close();
    } catch (closeErr) {
      const m = closeErr instanceof Error ? closeErr.message : String(closeErr);
      hilog.warn(DOMAIN, TAG, 'ResultSet.close failed: %{public}s', m);
    }
  }
}
