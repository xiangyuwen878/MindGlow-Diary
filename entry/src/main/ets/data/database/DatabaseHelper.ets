/**
 * DatabaseHelper — 数据库帮助类
 * 职责：数据库创建、表结构初始化、种子数据注入（无版本管理）
 *
 * 使用方：MemoDAO、QuoteDAO、StatsDAO（通过 new DatabaseHelper(context) 创建实例并调用 getRdbStore()）
 * 初始化：由各 DAO 的 init() 方法传入 Ability context 后创建实例
 */

import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SettingDAO } from './SettingDAO';
import { SeedData } from '../../data/SeedData';

const DOMAIN = 0x0000;
const TAG = 'DatabaseHelper';

export const DB_NAME = 'PersonalDiary.db';

export const DB_VERSION = 1;

// 表名常量
export const TABLE_MEMO = 'memo_data'; // 笔记表

export const TABLE_QUOTES = 'quotes'; // 名言表

export const TABLE_SETTINGS = 'app_settings'; // 设置表

// 笔记表列名
export const COLUMN_ID = 'id';

export const COLUMN_RECORD_DATE = 'recordDate';

export const COLUMN_TITLE = 'title';

export const COLUMN_SUMMARY = 'summary';

export const COLUMN_CONTENT = 'content';

export const COLUMN_CREATE_TIME = 'createTime';

export const COLUMN_UPDATE_TIME = 'updateTime';

export const COLUMN_LAST_VIEW_TIME = 'lastViewTime';

export const COLUMN_CARD_COLOR = 'cardColor';

// 设置表列名
export const COLUMN_SETTING_KEY = 'settingKey';

export const COLUMN_SETTING_VALUE = 'settingValue';

// 名言表列名
export const COLUMN_AUTHOR = 'author';

export const COLUMN_QUOTE_CREATE_TIME = 'createTime';

/**
 * 数据库帮助类
 * 职责：封装 RdbStore 获取、建表、种子数据注入与表结构迁移
 */
export class DatabaseHelper {
  private context: common.Context;

  constructor(context: common.Context) {
    this.context = context;
  }

  // ==================== 种子数据模式开关 ====================
  // true  → debug 模式，注入完整种子数据（35 条笔记 + 10 条名言）
  // false → release 模式，注入精简基础数据（1 条欢迎笔记 + 1 条名言）
  // 打包发布时，请将此值改为 false；日常开发调试时保持 true。
  private static readonly SEED_DATA_ENABLED = true;

  /**
   * 获取数据库连接并自动初始化
   * 如果数据库尚未初始化，会自动调用 initDatabase 完成建表和种子数据注入
   * @param config 数据库配置（名称、安全级别等）
   * @returns 已初始化的 rdbStore 实例
   */
  async getRdbStore(config: relationalStore.StoreConfig): Promise<relationalStore.RdbStore> {
    try {
      const store = await relationalStore.getRdbStore(this.context, config);
      await this.initDatabase(store);
      return store;
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'getRdbStore failed: %{public}s', msg);
      throw new Error(msg);
    }
  }

  /**
   * 数据库初始化主流程
   * 在事务中依次执行：建表 → 检测空库 → 按模式注入种子数据 → 初始化 SettingDAO
   * 任何一步失败都会自动回滚并抛出异常，调用方需处理事务回滚
   * @param store 已打开的 rdbStore 实例，由 getRdbStore() 获取
   */
  private async initDatabase(store: relationalStore.RdbStore): Promise<void> {
    try {
      store.beginTransaction();

      await this.createTables(store);

      const countResult = await store.querySql(`SELECT COUNT(*) AS count FROM ${TABLE_MEMO}`);
      let count = 0;
      if (countResult.rowCount > 0) {
        countResult.goToFirstRow();
        count = countResult.getLong(0);
      }
      countResult.close();

      if (count === 0) {
        hilog.info(DOMAIN, TAG, 'memo_data is empty, injecting seed data');
        try {
          const isDebug = await this.isDebugBuild();
          if (isDebug) {
            await SeedData.injectFull(store);
            hilog.info(DOMAIN, TAG, 'SeedData.injectFull completed (debug mode)');
          } else {
            await SeedData.injectLite(store);
            hilog.info(DOMAIN, TAG, 'SeedData.injectLite completed (release mode)');
          }
        } catch (e) {
          const errMsg = e instanceof Error ? e.message : String(e);
          hilog.error(DOMAIN, TAG, 'SeedData.inject failed: %{public}s', errMsg);
          throw new Error('种子数据注入失败: ' + errMsg);
        }
      }

      store.commit();
      hilog.info(DOMAIN, TAG, 'Database initialization completed');
      SettingDAO.getInstance().init(store);
      hilog.info(DOMAIN, TAG, 'SettingDAO initialized');
    } catch (error) {
      store.rollback(0).catch(() => {
        // TODO: Implement error handling.
      });
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'initDatabase failed: %{public}s', msg);
      throw new Error(msg);
    }
  }

  /**
   * 判断是否为 debug 构建
   * 根据 SEED_DATA_ENABLED 开关决定注入完整种子数据还是精简数据
   * @returns true 表示 debug 模式，注入完整种子数据
   */
  private async isDebugBuild(): Promise<boolean> {
    // 打包发布时，将 SEED_DATA_ENABLED 改为 false，即可切换到精简数据模式
    return DatabaseHelper.SEED_DATA_ENABLED;
  }

  /**
   * 创建所有数据表
   * 建表失败会抛出异常，调用方需处理事务回滚
   * @param store 已打开的 rdbStore 实例
   */
  private async createTables(store: relationalStore.RdbStore): Promise<void> {
    try {
      const createMemoSql = `
        CREATE TABLE IF NOT EXISTS ${TABLE_MEMO} (
          ${COLUMN_ID} INTEGER PRIMARY KEY AUTOINCREMENT,
          ${COLUMN_RECORD_DATE} INTEGER NOT NULL,
          ${COLUMN_TITLE} TEXT NOT NULL,
          ${COLUMN_SUMMARY} TEXT NOT NULL,
          ${COLUMN_CONTENT} TEXT NOT NULL,
          ${COLUMN_CREATE_TIME} INTEGER NOT NULL,
          ${COLUMN_UPDATE_TIME} INTEGER NOT NULL,
          ${COLUMN_LAST_VIEW_TIME} INTEGER NOT NULL,
          ${COLUMN_CARD_COLOR} TEXT NOT NULL
        );
      `;
      await store.executeSql(createMemoSql);
      hilog.info(DOMAIN, TAG, 'Created memo_data table');

      const createQuotesSql = `
        CREATE TABLE IF NOT EXISTS ${TABLE_QUOTES} (
          ${COLUMN_ID} INTEGER PRIMARY KEY AUTOINCREMENT,
          ${COLUMN_CONTENT} TEXT NOT NULL
        );
      `;
      await store.executeSql(createQuotesSql);
      hilog.info(DOMAIN, TAG, 'Created quotes table');

      await this.migrateQuotesTable(store);

      const createSettingsSql = `
        CREATE TABLE IF NOT EXISTS ${TABLE_SETTINGS} (
          ${COLUMN_SETTING_KEY} TEXT PRIMARY KEY,
          ${COLUMN_SETTING_VALUE} TEXT NOT NULL
        );
      `;
      await store.executeSql(createSettingsSql);
      hilog.info(DOMAIN, TAG, 'Created app_settings table');
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'createTables failed: %{public}s', msg);
      throw new Error(msg);
    }
  }

  /**
   * 表结构迁移：为 quotes 表添加缺失的列
   * 用于数据库版本升级，重复执行时会捕获异常（列已存在）
   * @param store 已打开的 rdbStore 实例
   */
  private async migrateQuotesTable(store: relationalStore.RdbStore): Promise<void> {
    try {
      await store.executeSql(
        `ALTER TABLE ${TABLE_QUOTES} ADD COLUMN ${COLUMN_AUTHOR} TEXT NOT NULL DEFAULT ''`
      );
      hilog.info(DOMAIN, TAG, 'quotes table: added author column');
    } catch (e) {
      hilog.info(DOMAIN, TAG, 'quotes table: author column may already exist');
    }
    try {
      await store.executeSql(
        `ALTER TABLE ${TABLE_QUOTES} ADD COLUMN ${COLUMN_QUOTE_CREATE_TIME} INTEGER NOT NULL DEFAULT 0`
      );
      hilog.info(DOMAIN, TAG, 'quotes table: added createTime column');
    } catch (e) {
      hilog.info(DOMAIN, TAG, 'quotes table: createTime column may already exist');
    }
  }
}
