/**
 * SettingDAO — 键值对设置数据访问对象
 * 职责：app_settings 表的存取操作
 *
 * 使用场景：
 * - 存储搜索历史、搜索配置
 * - 存储自动备份频率、导入导出设置
 * - 存储其他应用级偏好设置
 *
 * 初始化：由 DatabaseHelper.initDatabase() 调用 init() 传入 rdbStore
 */

import { relationalStore } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { COLUMN_SETTING_KEY, COLUMN_SETTING_VALUE, TABLE_SETTINGS } from './DatabaseHelper';

const DOMAIN = 0x0000;
const TAG = 'SettingDAO';

export class SettingDAO {
  private static instance: SettingDAO;
  private rdbStore: relationalStore.RdbStore | null = null;

  private constructor() {
  }

  /**
   * 获取单例实例
   * @returns SettingDAO 单例
   */
  static getInstance(): SettingDAO {
    if (!SettingDAO.instance) {
      SettingDAO.instance = new SettingDAO();
    }
    return SettingDAO.instance;
  }

  /**
   * 初始化数据库连接
   * 由 DatabaseHelper.initDatabase() 在数据库初始化完成后调用
   * @param store 已打开的 rdbStore 实例
   */
  init(store: relationalStore.RdbStore): void {
    this.rdbStore = store;
  }

  /**
   * 保存字符串类型的设置（存在则更新，不存在则插入）
   * @param key 设置键名，唯一标识
   * @param value 设置值，字符串类型
   */
  async saveSetting(key: string, value: string): Promise<void> {
    if (this.rdbStore === null) {
      hilog.warn(DOMAIN, TAG, 'saveSetting: rdbStore is null, cannot save key=%{public}s', key);
      return;
    }
    try {
      const values: relationalStore.ValuesBucket = {};
      values[COLUMN_SETTING_KEY] = key;
      values[COLUMN_SETTING_VALUE] = value;

      const predicates = new relationalStore.RdbPredicates(TABLE_SETTINGS);
      predicates.equalTo(COLUMN_SETTING_KEY, key);
      const rs = await this.rdbStore.query(predicates);

      if (rs.rowCount > 0) {
        await this.rdbStore.update(values, predicates);
      } else {
        await this.rdbStore.insert(TABLE_SETTINGS, values);
      }
      rs.close();
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'saveSetting failed: %{public}s', msg);
    }
  }

  /**
   * 读取字符串类型的设置
   * @param key 设置键名
   * @param defaultValue 键不存在或读取失败时的默认返回值
   * @returns 设置值，不存在时返回 defaultValue
   */
  async getSetting(key: string, defaultValue: string = ''): Promise<string> {
    if (this.rdbStore === null) {
      return defaultValue;
    }
    let rs: relationalStore.ResultSet | null = null;
    try {
      const sql = `SELECT ${COLUMN_SETTING_VALUE} FROM ${TABLE_SETTINGS} WHERE ${COLUMN_SETTING_KEY} = ?`;
      rs = await this.rdbStore.querySql(sql, [key]);
      if (rs.goToFirstRow()) {
        return rs.getString(rs.getColumnIndex(COLUMN_SETTING_VALUE));
      }
      return defaultValue;
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'getSetting failed: %{public}s', msg);
      return defaultValue;
    } finally {
      if (rs !== null) {
        try {
          rs.close();
        } catch (closeErr) { /* ignore */
        }
      }
    }
  }

  /**
   * 将对象序列化为 JSON 后保存
   * 内部调用 saveSetting，自动处理 JSON.stringify
   * @param key 设置键名
   * @param value 任意可序列化的对象
   */
  async saveJSONSetting<T>(key: string, value: T): Promise<void> {
    try {
      const jsonStr = JSON.stringify(value);
      await this.saveSetting(key, jsonStr);
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'saveJSONSetting failed: key=%{public}s, error=%{public}s', key, msg);
    }
  }

  /**
   * 读取 JSON 设置并反序列化为对象
   * 解析失败或键不存在时返回 defaultValue，不会抛出异常
   * @param key 设置键名
   * @param defaultValue 解析失败或键不存在时的默认值
   * @returns 反序列化后的对象
   */
  async getJSONSetting<T>(key: string, defaultValue: T): Promise<T> {
    try {
      const str = await this.getSetting(key, '');
      if (str === '') {
        return defaultValue;
      }
      return JSON.parse(str) as T;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'getJSONSetting parse failed');
      return defaultValue;
    }
  }
}
