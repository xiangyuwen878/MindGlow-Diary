/**
 * QuoteDAO — 名言数据访问对象
 * 职责：quotes 表的纯 CRUD，不含业务逻辑、不含缓存
 *
 * 使用方：QuoteService、HomeService
 * 初始化：由 MemoService.init() 统一初始化（三个 DAO 共享同一数据库文件）
 */

import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Quote } from '../model/DataModel';
import {
  DatabaseHelper,
  DB_NAME,
  TABLE_QUOTES,
  COLUMN_ID,
  COLUMN_CONTENT,
  COLUMN_AUTHOR,
  COLUMN_QUOTE_CREATE_TIME
} from './DatabaseHelper';

const DOMAIN = 0x0000;
const TAG = 'QuoteDAO';

/**
 * 名言数据访问对象
 * 职责：quotes 表的纯 CRUD，单例模式
 */
export class QuoteDAO {
  private static instance: QuoteDAO;
  private rdbStore: relationalStore.RdbStore | null = null;
  private initPromise: Promise<void> | null = null;

  private constructor() {
  }

  static getInstance(): QuoteDAO {
    if (!QuoteDAO.instance) {
      QuoteDAO.instance = new QuoteDAO();
    }
    return QuoteDAO.instance;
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

  // ==================== 名言 CRUD ====================

  /**
   * 随机获取一条名言
   * 使用 OFFSET 随机偏移实现，数据量大时需评估性能
   * @returns 随机名言，无数据时返回 null
   */
  async getRandomQuote(): Promise<Quote | null> {
    if (this.rdbStore === null) {
      return null;
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      const countSql = `SELECT COUNT(*) AS count FROM ${TABLE_QUOTES}`;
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
      const sql = `SELECT * FROM ${TABLE_QUOTES} LIMIT 1 OFFSET ${randomOffset}`;
      rs = await this.rdbStore.querySql(sql);

      if (!rs.goToFirstRow()) {
        return null;
      }
      return Quote.fromRow({
        id: rs.getLong(rs.getColumnIndex(COLUMN_ID)),
        content: rs.getString(rs.getColumnIndex(COLUMN_CONTENT)),
        author: rs.getString(rs.getColumnIndex(COLUMN_AUTHOR)),
        createTime: rs.getLong(rs.getColumnIndex(COLUMN_QUOTE_CREATE_TIME))
      });
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getRandomQuote: %{public}s', msg);
      return null;
    } finally {
      this.closeResultSet(rs);
    }
  }

  /**
   * 获取所有名言列表
   * @param sortAsc 排序方向，true 为正序（按创建时间从旧到新），false 为倒序
   * @returns 名言列表，无数据时返回空数组
   */
  async getAllQuotes(sortAsc: boolean = true): Promise<Quote[]> {
    hilog.info(DOMAIN, TAG, '[HOME_DAO] getAllQuotes: 开始，sortAsc=%{public}s', String(sortAsc));
    if (this.rdbStore === null) {
      hilog.info(DOMAIN, TAG, '[HOME_DAO] getAllQuotes: rdbStore is null');
      return [];
    }
    const order = sortAsc ? 'ASC' : 'DESC';
    const sql = `SELECT * FROM ${TABLE_QUOTES} ORDER BY ${COLUMN_QUOTE_CREATE_TIME} ${order}`;
    const results = await this.queryList(sql, undefined, (rs) =>
    Quote.fromRow({
      id: rs.getLong(rs.getColumnIndex(COLUMN_ID)),
      content: rs.getString(rs.getColumnIndex(COLUMN_CONTENT)),
      author: rs.getString(rs.getColumnIndex(COLUMN_AUTHOR)),
      createTime: rs.getLong(rs.getColumnIndex(COLUMN_QUOTE_CREATE_TIME))
    })
    );
    hilog.info(DOMAIN, TAG, 'getAllQuotes: 完成，返回 %{public}d 条', results.length);
    return results;
  }

  /**
   * 根据 ID 获取名言
   * @param id 名言 ID
   * @returns 名言对象，不存在时返回 null
   */
  async getQuoteById(id: number): Promise<Quote | null> {
    if (this.rdbStore === null) {
      return null;
    }
    const sql = `SELECT * FROM ${TABLE_QUOTES} WHERE ${COLUMN_ID} = ?`;
    return this.queryOne(sql, [id.toString()], (rs) =>
    Quote.fromRow({
      id: rs.getLong(rs.getColumnIndex(COLUMN_ID)),
      content: rs.getString(rs.getColumnIndex(COLUMN_CONTENT)),
      author: rs.getString(rs.getColumnIndex(COLUMN_AUTHOR)),
      createTime: rs.getLong(rs.getColumnIndex(COLUMN_QUOTE_CREATE_TIME))
    })
    );
  }

  async insertQuote(content: string, author: string): Promise<number> {
    if (this.rdbStore === null) {
      return -1;
    }
    const now = Date.now();
    const bucket: relationalStore.ValuesBucket = {};
    bucket[COLUMN_CONTENT] = content;
    bucket[COLUMN_AUTHOR] = author;
    bucket[COLUMN_QUOTE_CREATE_TIME] = now;
    try {
      return await this.rdbStore.insert(TABLE_QUOTES, bucket);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'insertQuote: %{public}s', msg);
      return -1;
    }
  }

  async updateQuote(id: number, content: string, author: string): Promise<number> {
    if (this.rdbStore === null) {
      return 0;
    }
    const bucket: relationalStore.ValuesBucket = {};
    bucket[COLUMN_CONTENT] = content;
    bucket[COLUMN_AUTHOR] = author;
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_QUOTES);
      predicates.equalTo(COLUMN_ID, id);
      return await this.rdbStore.update(bucket, predicates);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'updateQuote: %{public}s', msg);
      return 0;
    }
  }

  async deleteQuote(id: number): Promise<number> {
    if (this.rdbStore === null) {
      return 0;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_QUOTES);
      predicates.equalTo(COLUMN_ID, id);
      return await this.rdbStore.delete(predicates);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'deleteQuote: %{public}s', msg);
      return 0;
    }
  }

  /**
   * 根据内容判断名言是否已存在
   * 精确匹配，用于去重
   * @param content 名言内容
   * @returns true 表示已存在
   */
  async quoteExistsByContent(content: string): Promise<boolean> {
    if (this.rdbStore === null) {
      return false;
    }
    const sql = `SELECT COUNT(*) AS cnt FROM ${TABLE_QUOTES} WHERE ${COLUMN_CONTENT} = ?`;
    const count = await this.queryOne(sql, [content], (rs) => rs.getLong(rs.getColumnIndex('cnt')));
    return (count ?? 0) > 0;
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
