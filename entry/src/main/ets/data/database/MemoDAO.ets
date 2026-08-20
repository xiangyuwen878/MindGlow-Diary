/**
 * MemoDAO — 数据访问对象
 * 职责：memo_data 表的纯 CRUD，不含业务逻辑、不含缓存
 *
 * 使用方：MemoService、CategoryService、SearchService
 * 初始化：由各 Service 调用 init()，传入 Ability context
 * 说明：quotes 表操作已拆至 QuoteDAO，统计聚合已拆至 StatsDAO
 */

import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Memo, MemoCreate, MemoUpdate, YearCount, MonthCount } from '../model/DataModel';
import { DateUtils } from '../../utils/DateUtils';
import {
  DatabaseHelper,
  DB_NAME,
  TABLE_MEMO,
  COLUMN_ID,
  COLUMN_RECORD_DATE,
  COLUMN_TITLE,
  COLUMN_SUMMARY,
  COLUMN_CONTENT,
  COLUMN_CREATE_TIME,
  COLUMN_UPDATE_TIME,
  COLUMN_LAST_VIEW_TIME,
  COLUMN_CARD_COLOR
} from './DatabaseHelper';

const DOMAIN = 0x0000;
const TAG = 'MemoDAO';

/**
 * 数据访问对象
 * 职责：memo_data 表的纯 CRUD，不含业务逻辑、不含缓存
 */
export class MemoDAO {
  private static instance: MemoDAO;
  private rdbStore: relationalStore.RdbStore | null = null;
  private initPromise: Promise<void> | null = null;

  private constructor() {
  }

  static getInstance(): MemoDAO {
    if (!MemoDAO.instance) {
      MemoDAO.instance = new MemoDAO();
    }
    return MemoDAO.instance;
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
   * 创建 DatabaseHelper 实例并获取 rdbStore，失败时清理状态并抛出异常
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

  // ==================== Memo CRUD ====================

  /**
   * 插入一条新笔记
   * @param memo 笔记创建数据（包含 title、summary、content、recordDate、cardColor）
   * @returns 新笔记 ID，插入失败返回 -1
   */
  async insertMemo(memo: MemoCreate): Promise<number> {
    if (this.rdbStore === null) {
      hilog.error(DOMAIN, TAG, 'insertMemo: rdbStore is null');
      return -1;
    }

    const now = Date.now();
    const bucket: relationalStore.ValuesBucket = {};
    bucket[COLUMN_RECORD_DATE] = memo.recordDate;
    bucket[COLUMN_TITLE] = memo.title;
    bucket[COLUMN_SUMMARY] = memo.summary;
    bucket[COLUMN_CONTENT] = memo.content;
    bucket[COLUMN_CREATE_TIME] = now;
    bucket[COLUMN_UPDATE_TIME] = now;
    bucket[COLUMN_LAST_VIEW_TIME] = now;
    bucket[COLUMN_CARD_COLOR] = memo.cardColor;

    try {
      const result = await this.rdbStore.insert(TABLE_MEMO, bucket);
      return result;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'insertMemo: %{public}s', msg);
      return -1;
    }
  }

  /**
   * 根据 ID 获取单条笔记
   * @param id 笔记 ID
   * @returns 笔记对象，不存在时返回 null
   */
  async getMemoById(id: number): Promise<Memo | null> {
    if (this.rdbStore === null) {
      return null;
    }
    const sql = `SELECT * FROM ${TABLE_MEMO} WHERE ${COLUMN_ID} = ?`;
    return this.queryOne(sql, [id.toString()], (rs) => this.mapMemoRow(rs));
  }

  /**
   * 获取全部笔记列表
   * 按 ID 正序排列，无数据时返回空数组
   * @returns 全部笔记列表
   */
  async getAllMemos(): Promise<Memo[]> {
    if (this.rdbStore === null) {
      return [];
    }
    const sql = `SELECT * FROM ${TABLE_MEMO} ORDER BY ${COLUMN_ID} ASC`;
    return this.queryList(sql, undefined, (rs) => this.mapMemoRow(rs));
  }

  /**
   * 更新笔记
   * 仅更新传入的字段，未传入的字段保持不变
   * @param id 笔记 ID
   * @param updates 要更新的字段
   * @returns 受影响行数，更新失败返回 0
   */
  async updateMemo(id: number, updates: MemoUpdate): Promise<number> {
    if (this.rdbStore === null) {
      return 0;
    }

    const bucket: relationalStore.ValuesBucket = {};
    bucket[COLUMN_UPDATE_TIME] = Date.now();

    if (updates.title !== undefined) {
      bucket[COLUMN_TITLE] = updates.title;
    }
    if (updates.summary !== undefined) {
      bucket[COLUMN_SUMMARY] = updates.summary;
    }
    if (updates.content !== undefined) {
      bucket[COLUMN_CONTENT] = updates.content;
    }
    if (updates.recordDate !== undefined) {
      bucket[COLUMN_RECORD_DATE] = updates.recordDate;
    }
    if (updates.cardColor !== undefined) {
      bucket[COLUMN_CARD_COLOR] = updates.cardColor;
    }

    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_MEMO);
      predicates.equalTo(COLUMN_ID, id);
      return await this.rdbStore.update(bucket, predicates);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'updateMemo: %{public}s', msg);
      return 0;
    }
  }

  /**
   * 按标题、记录日期、内容查找笔记
   * 用于导入时的冲突检测
   * @param title 笔记标题
   * @param recordDate 记录日期（时间戳）
   * @param content 笔记内容
   * @returns 匹配的笔记，不存在时返回 null
   */
  async findMemoByTitleDateContent(title: string, recordDate: number, content: string): Promise<Memo | null> {
    if (this.rdbStore === null) {
      return null;
    }
    const sql =
      `SELECT * FROM ${TABLE_MEMO} WHERE ${COLUMN_TITLE} = ? AND ${COLUMN_RECORD_DATE} = ? AND ${COLUMN_CONTENT} = ? LIMIT 1`;
    return this.queryOne(sql, [title, recordDate.toString(), content], (rs) => this.mapMemoRow(rs));
  }

  /**
   * 根据 ID 删除笔记
   * @param id 笔记 ID
   * @returns 受影响行数
   */
  async deleteMemo(id: number): Promise<number> {
    if (this.rdbStore === null) {
      return 0;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_MEMO);
      predicates.equalTo(COLUMN_ID, id);
      return await this.rdbStore.delete(predicates);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'deleteMemo: %{public}s', msg);
      return 0;
    }
  }

  // ==================== 首页查询 ====================

  /**
   * 获取最新创建的一条笔记
   * 按 createTime 倒序排列，返回第一条
   * 用于首页"最新笔记"展示
   */
  async getLatestMemo(): Promise<Memo | null> {
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getLatestMemo: rdbStore is null');
      return null;
    }
    const sql = `SELECT * FROM ${TABLE_MEMO} ORDER BY ${COLUMN_CREATE_TIME} DESC LIMIT 1`;
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await this.rdbStore.querySql(sql);
      if (!rs.goToFirstRow()) {
        hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getLatestMemo: 查询结果为空');
        return null;
      }
      const memo = this.mapMemoRow(rs);
      hilog.info(DOMAIN, TAG,
        '【RLS】[DAO层] getLatestMemo: 返回 memo id=%{public}d, title=%{public}s, createTime=%{public}s',
        memo.id, memo.title, String(memo.createTime));
      return memo;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getLatestMemo: %{public}s', msg);
      return null;
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 获取最近查看的一条笔记
   * 按 lastViewTime 倒序排列，返回第一条
   * 用于首页"最近访问"展示
   */
  async getRecentlyViewedMemo(): Promise<Memo | null> {
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] getRecentlyViewedMemo: rdbStore is null');
      return null;
    }
    const sql = `SELECT * FROM ${TABLE_MEMO} ORDER BY ${COLUMN_LAST_VIEW_TIME} DESC LIMIT 1`;
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await this.rdbStore.querySql(sql);
      if (!rs.goToFirstRow()) {
        hilog.info(DOMAIN, TAG, 'getRecentlyViewedMemo: 查询结果为空');
        return null;
      }
      const memo = this.mapMemoRow(rs);
      hilog.info(DOMAIN, TAG,
        '【RLS】[DAO层] getRecentlyViewedMemo: 返回 memo id=%{public}d, title=%{public}s, lastViewTime=%{public}s',
        memo.id, memo.title, String(memo.lastViewTime));
      return memo;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getRecentlyViewedMemo failed: %{public}s', msg);
      return null;
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 更新笔记的最后查看时间
   * 更新后会执行验证查询，确认更新已生效
   * @param id 笔记 ID
   * @returns 受影响行数
   */
  async updateLastViewTime(id: number): Promise<number> {
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '【RLS】[DAO层] updateLastViewTime: rdbStore is null, id=%{public}d', id);
      return 0;
    }
    const now = Date.now();
    const bucket: relationalStore.ValuesBucket = {};
    bucket[COLUMN_LAST_VIEW_TIME] = now;
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_MEMO);
      predicates.equalTo(COLUMN_ID, id);
      hilog.info(DOMAIN, TAG, 'updateLastViewTime: 准备更新 id=%{public}d, lastViewTime=%{public}s', id, String(now));
      const affectedRows = await this.rdbStore.update(bucket, predicates);
      hilog.info(DOMAIN, TAG,
        '【RLS】[DAO层] updateLastViewTime: 更新完成 id=%{public}d, lastViewTime=%{public}s, affectedRows=%{public}d',
        id, String(now), affectedRows);
      if (affectedRows === now) {
        hilog.warn(DOMAIN, TAG,
          '【RLS】[DAO层] updateLastViewTime: affectedRows 等于时间戳，疑似 rdbStore.update 返回值异常');
      }
      // 立即查询确认更新结果
      const verifySql = `SELECT ${COLUMN_ID}, ${COLUMN_LAST_VIEW_TIME} FROM ${TABLE_MEMO} WHERE ${COLUMN_ID} = ?`;
      let rs: relationalStore.ResultSet | null = null;
      try {
        rs = await this.rdbStore.querySql(verifySql, [id.toString()]);
        if (rs.goToFirstRow()) {
          const dbId = rs.getLong(rs.getColumnIndex(COLUMN_ID));
          const dbLastViewTime = rs.getLong(rs.getColumnIndex(COLUMN_LAST_VIEW_TIME));
          hilog.info(DOMAIN, TAG,
            '【RLS】[DAO层] updateLastViewTime: 验证查询 id=%{public}d, dbLastViewTime=%{public}s, 期望=%{public}s, 匹配=%{public}s',
            dbId, String(dbLastViewTime), String(now), String(dbLastViewTime === now));
        } else {
          hilog.warn(DOMAIN, TAG, '【RLS】[DAO层] updateLastViewTime: 验证查询未找到 id=%{public}d', id);
        }
      } catch (e) {
        hilog.error(DOMAIN, TAG, 'updateLastViewTime 验证查询异常: %{public}s', String(e));
      } finally {
        this.closeResultSet(rs);
      }
      return affectedRows;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'updateLastViewTime failed: %{public}s', msg);
      return 0;
    }
  }

  // ==================== 分类浏览 ====================

  /**
   * 按年份查询笔记列表
   * @param year 年份（如 2026）
   * @param ascending 排序方向，true 为正序（旧→新），false 为倒序（新→旧）
   * @returns 该年份的笔记列表
   */
  async getMemosByYear(year: number, ascending: boolean): Promise<Memo[]> {
    if (this.rdbStore === null) {
      return [];
    }
    const range = DateUtils.getYearRange(year);
    const order = ascending ? 'ASC' : 'DESC';
    const sql =
      `SELECT * FROM ${TABLE_MEMO} WHERE ${COLUMN_RECORD_DATE} >= ? AND ${COLUMN_RECORD_DATE} < ? ORDER BY ${COLUMN_RECORD_DATE} ${order}`;
    return this.queryList(sql, [range.start.toString(), range.end.toString()], (rs) => this.mapMemoRow(rs));
  }

  /**
   * 按年月查询笔记列表
   * @param year 年份（如 2026）
   * @param month 月份（1-12）
   * @param ascending 排序方向，true 为正序（旧→新），false 为倒序（新→旧）
   * @returns 该月份的笔记列表
   */
  async getMemosByYearMonth(year: number, month: number, ascending: boolean): Promise<Memo[]> {
    if (this.rdbStore === null) {
      return [];
    }
    const range = DateUtils.getMonthRange(year, month);
    const order = ascending ? 'ASC' : 'DESC';
    const sql =
      `SELECT * FROM ${TABLE_MEMO} WHERE ${COLUMN_RECORD_DATE} >= ? AND ${COLUMN_RECORD_DATE} < ? ORDER BY ${COLUMN_RECORD_DATE} ${order}`;
    return this.queryList(sql, [range.start.toString(), range.end.toString()], (rs) => this.mapMemoRow(rs));
  }

  /**
   * 按年份聚合笔记数量
   * 返回每个有笔记的年份及其对应的笔记总数，按年份倒序排列
   * @returns 年份统计列表，无数据时返回空数组
   */
  async getYearsWithCount(): Promise<YearCount[]> {
    if (this.rdbStore === null) {
      hilog.warn(DOMAIN, TAG, 'getYearsWithCount: rdbStore is null, database not initialized');
      return [];
    }
    const sql = `SELECT ${COLUMN_RECORD_DATE} FROM ${TABLE_MEMO}`;
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await this.rdbStore.querySql(sql);
      let totalRows = 0;
      const yearMap = new Map<string, number>();
      if (rs.goToFirstRow()) {
        do {
          totalRows++;
          const ts = rs.getLong(rs.getColumnIndex(COLUMN_RECORD_DATE));
          const ydm = DateUtils.getYearMonthDay(ts);
          const yearKey = ydm.year.toString();
          yearMap.set(yearKey, (yearMap.get(yearKey) || 0) + 1);
        } while (rs.goToNextRow());
      }
      const yearsArr: YearCount[] = [];
      yearMap.forEach((count: number, year: string) => {
        const yc: YearCount = { year: year, count: count };
        yearsArr.push(yc);
      });
      const years: YearCount[] = yearsArr.sort((a: YearCount, b: YearCount) => parseInt(b.year) - parseInt(a.year));
      hilog.info(DOMAIN, TAG, 'getYearsWithCount: totalRows=%{public}d, yearCount=%{public}d', totalRows, years.length);
      return years;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getYearsWithCount: %{public}s', msg);
      return [];
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 按指定年份聚合每月笔记数量
   * 返回该年份内有笔记的月份及其对应的笔记总数，按月份正序排列
   * @param year 年份（如 2026）
   * @returns 月份统计列表，无数据时返回空数组
   */
  async getMonthsWithCount(year: number): Promise<MonthCount[]> {
    if (this.rdbStore === null) {
      hilog.warn(DOMAIN, TAG, 'getMonthsWithCount: rdbStore is null, database not initialized');
      return [];
    }
    const range = DateUtils.getYearRange(year);
    const sql =
      `SELECT ${COLUMN_RECORD_DATE} FROM ${TABLE_MEMO} WHERE ${COLUMN_RECORD_DATE} >= ? AND ${COLUMN_RECORD_DATE} < ?`;
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await this.rdbStore.querySql(sql, [range.start.toString(), range.end.toString()]);
      let totalRows = 0;
      const monthMap = new Map<number, number>();
      if (rs.goToFirstRow()) {
        do {
          totalRows++;
          const ts = rs.getLong(rs.getColumnIndex(COLUMN_RECORD_DATE));
          const ydm = DateUtils.getYearMonthDay(ts);
          monthMap.set(ydm.month, (monthMap.get(ydm.month) || 0) + 1);
        } while (rs.goToNextRow());
      }
      const monthsArr: MonthCount[] = [];
      monthMap.forEach((count: number, month: number) => {
        const mc: MonthCount = { month: month, count: count };
        monthsArr.push(mc);
      });
      const months: MonthCount[] = monthsArr.sort((a: MonthCount, b: MonthCount) => a.month - b.month);
      hilog.info(DOMAIN, TAG, 'getMonthsWithCount: year=%{public}d, totalRows=%{public}d, monthCount=%{public}d', year,
        totalRows, months.length);
      return months;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getMonthsWithCount: %{public}s', msg);
      return [];
    } finally {
      this.closeResultSet(rs);
    }
  }

  // ==================== 搜索 ====================

  /**
   * 全文搜索笔记
   * 支持多关键词，空格分隔，AND 逻辑（每个关键词都要匹配）
   * 搜索范围：标题、摘要、正文
   * @param keyword 搜索关键词，空格分隔多个关键词
   * @returns 匹配的笔记列表，按更新时间倒序
   */
  async searchMemos(keyword: string): Promise<Memo[]> {
    hilog.info(DOMAIN, TAG, '[HOME_DAO] searchMemos: 开始，keyword=%{public}s', keyword);
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] searchMemos: rdbStore is null');
      return [];
    }

    const processedKeyword = keyword.trim();
    if (processedKeyword.length === 0) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] searchMemos: keyword 为空');
      return [];
    }

    const keywords = processedKeyword.split(' ').filter(k => k.length > 0);
    if (keywords.length === 0) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] searchMemos: keywords 为空');
      return [];
    }

    let whereClause = '';
    const params: string[] = [];

    keywords.forEach((key, index) => {
      if (index > 0) {
        whereClause += ' AND ';
      }
      whereClause += `(${COLUMN_TITLE} LIKE ? OR ${COLUMN_SUMMARY} LIKE ? OR ${COLUMN_CONTENT} LIKE ?)`;
      const likeKey = `%${key}%`;
      params.push(likeKey, likeKey, likeKey);
    });

    const sql = `SELECT * FROM ${TABLE_MEMO} WHERE ${whereClause} ORDER BY ${COLUMN_UPDATE_TIME} DESC`;
    const results = await this.queryList(sql, params, (rs) => this.mapMemoRow(rs));
    hilog.info(DOMAIN, TAG, '[HOME_DAO] searchMemos: 完成，返回 %{public}d 条', results.length);
    return results;
  }

  // ==================== 随机心理学知识 ====================

  /**
   * 随机获取一条笔记
   * 使用 OFFSET 随机偏移实现，数据量大时需评估性能
   * @returns 随机笔记，无数据时返回 null
   */
  async getRandomMemo(): Promise<Memo | null> {
    if (this.rdbStore === null) {
      return null;
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      const countSql = `SELECT COUNT(*) AS count FROM ${TABLE_MEMO}`;
      rs = await this.rdbStore.querySql(countSql);
      if (!rs.goToFirstRow()) {
        this.closeResultSet(rs);
        return null;
      }
      const count = rs.getLong(rs.getColumnIndex('count'));
      this.closeResultSet(rs);
      rs = null;

      if (count === 0) {
        return null;
      }

      const randomOffset = Math.floor(Math.random() * count);
      const sql = `SELECT * FROM ${TABLE_MEMO} LIMIT 1 OFFSET ${randomOffset}`;
      rs = await this.rdbStore.querySql(sql);

      if (!rs.goToFirstRow()) {
        return null;
      }
      return this.mapMemoRow(rs);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getRandomMemo: %{public}s', msg);
      return null;
    } finally {
      this.closeResultSet(rs);
    }
  }

  // ==================== 事务 ====================

  /**
   * 在事务中执行数据库操作
   * 自动管理 BEGIN/COMMIT/ROLLBACK，操作失败自动回滚
   * @param operations 接收 rdbStore 并返回结果的操作函数
   * @returns 操作结果，失败时返回 null
   */
  async executeInTransaction<T>(operations: (store: relationalStore.RdbStore) => Promise<T>): Promise<T | null> {
    if (this.rdbStore === null) {
      return null;
    }
    try {
      await this.rdbStore.executeSql('BEGIN TRANSACTION');
      const result = await operations(this.rdbStore);
      await this.rdbStore.executeSql('COMMIT');
      return result;
    } catch (e) {
      try {
        await this.rdbStore!.executeSql('ROLLBACK');
      } catch (rollbackErr) {
        hilog.error(DOMAIN, TAG, 'Rollback failed: %{public}s', String(rollbackErr));
      }
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'executeInTransaction: %{public}s', msg);
      return null;
    }
  }

  // ==================== 内部辅助 ====================

  /**
   * 查询单条记录并映射
   * @param sql SQL 语句
   * @param params 参数列表
   * @param mapper 结果集映射函数
   * @returns 映射后的对象，无结果时返回 null
   */
  private async queryOne<T>(
    sql: string,
    params: string[] = [],
    mapper: (rs: relationalStore.ResultSet) => T
  ): Promise<T | null> {
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] queryOne: rdbStore is null');
      return null;
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] queryOne: sql=%{public}s, params=%{public}s', sql, JSON.stringify(params));
      rs = await this.rdbStore.querySql(sql, params);
      if (!rs.goToFirstRow()) {
        hilog.info(DOMAIN, TAG, '[HOME_DAO] queryOne: 无结果');
        return null;
      }
      const result = mapper(rs);
      hilog.info(DOMAIN, TAG, 'queryOne: 返回结果');
      return result;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, '[HOME_DAO] queryOne failed: %{public}s', msg);
      return null;
    } finally {
      this.closeResultSet(rs);
    }
  }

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

  private mapMemoRow(rs: relationalStore.ResultSet): Memo {
    try {
      return Memo.fromRow({
        id: rs.getLong(rs.getColumnIndex(COLUMN_ID)),
        recordDate: rs.getLong(rs.getColumnIndex(COLUMN_RECORD_DATE)),
        title: rs.getString(rs.getColumnIndex(COLUMN_TITLE)),
        summary: rs.getString(rs.getColumnIndex(COLUMN_SUMMARY)),
        content: rs.getString(rs.getColumnIndex(COLUMN_CONTENT)),
        createTime: rs.getLong(rs.getColumnIndex(COLUMN_CREATE_TIME)),
        updateTime: rs.getLong(rs.getColumnIndex(COLUMN_UPDATE_TIME)),
        lastViewTime: rs.getLong(rs.getColumnIndex(COLUMN_LAST_VIEW_TIME)),
        cardColor: rs.getString(rs.getColumnIndex(COLUMN_CARD_COLOR))
      });
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'mapMemoRow: %{public}s', msg);
      return new Memo();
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
