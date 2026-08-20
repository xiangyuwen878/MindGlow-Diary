/**
 * AppStateManager — AppStore 便捷封装层 + 事件发布订阅
 * 职责：封装 AppStore 常用操作，提供事件发布订阅机制
 *
 * 使用方：所有页面和服务
 * 初始化：单例模式，首次调用 getInstance() 时创建，自动订阅 AppStore
 */

import { hilog } from '@kit.PerformanceAnalysisKit';
import { appStore } from '../store/store';
import { AppStateKeys, OperationType, EventData } from '../store/types';

export { AppStateKeys, OperationType, EventData } from '../store/types';

const DOMAIN = 0x0000;
const TAG = 'AppStateManager';

const eventHub: Map<string, Array<(data?: EventData) => void>> = new Map();

export class AppStateManager {
  /**
   * AppStore 便捷封装层 + 事件发布订阅
   * 职责：封装 AppStore 常用操作，提供事件发布订阅机制
   */
  private static instance: AppStateManager;

  private constructor() {
    appStore.subscribe(() => {
      hilog.info(DOMAIN, TAG, 'State changed');
    });
  }

  /**
   * 获取单例实例
   * @returns AppStateManager 单例
   */
  static getInstance(): AppStateManager {
    if (!AppStateManager.instance) {
      AppStateManager.instance = new AppStateManager();
    }
    return AppStateManager.instance;
  }

  /**
   * 设置页面刷新标志
   * 透传 AppStore.setRefreshNeeded
   * @param key 页面标识键
   * @param value 是否需刷新，默认 true
   */
  setRefreshNeeded(key: AppStateKeys, value: boolean = true): void {
    if (!value) {
      return;
    }
    appStore.setRefreshNeeded(key);
    hilog.info(DOMAIN, TAG, 'setRefreshNeeded: %{public}s', key);
  }

  /**
   * 获取页面是否需要刷新
   * 透传 AppStore.getRefreshNeeded
   * @param key 页面标识键
   * @returns true 表示需要刷新
   */
  getRefreshNeeded(key: AppStateKeys): boolean {
    return appStore.getRefreshNeeded(key);
  }

  /**
   * 清除页面刷新标志
   * 透传 AppStore.clearRefreshNeeded
   * @param key 页面标识键
   */
  clearRefreshNeeded(key: AppStateKeys): void {
    appStore.clearRefreshNeeded(key);
    hilog.info(DOMAIN, TAG, 'clearRefreshNeeded: %{public}s', key);
  }

  /**
   * 记录操作
   * 写入操作历史，并自动触发相关页面的刷新标志
   * @param operation 操作类型
   * @param dataId 关联数据 ID（可选）
   */
  recordOperation(operation: OperationType, dataId?: number): void {
    appStore.recordOperation(operation, dataId);

    switch (operation) {
      case OperationType.CREATE:
      case OperationType.UPDATE:
      case OperationType.DELETE:
      case OperationType.IMPORT:
        this.setRefreshNeeded(AppStateKeys.HOME_REFRESH_NEEDED);
        this.setRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED);
        break;
    }

    this.emit('dataChanged', { operation, dataId });
    hilog.info(DOMAIN, TAG, 'recordOperation: %{public}s, dataId: %{public}d', operation, dataId || 0);
  }

  /**
   * 获取最近一次操作类型
   * 透传 AppStore.getLastOperation
   * @returns 操作类型字符串，无记录时返回空字符串
   */
  getLastOperation(): string {
    const op = appStore.getLastOperation();
    return op ? op.toString() : '';
  }

  /**
   * 订阅事件
   * 注册事件监听器，事件触发时回调
   * @param event 事件名称
   * @param callback 事件回调函数
   */
  on(event: string, callback: (data?: EventData) => void): void {
    if (!eventHub.has(event)) {
      eventHub.set(event, []);
    }
    eventHub.get(event)?.push(callback);
  }

  /**
   * 取消订阅事件
   * 移除事件监听器
   * @param event 事件名称
   * @param callback 要移除的事件回调函数
   */
  off(event: string, callback: (data?: EventData) => void): void {
    const callbacks = eventHub.get(event);
    if (callbacks) {
      const index = callbacks.indexOf(callback);
      if (index > -1) {
        callbacks.splice(index, 1);
      }
    }
  }

  /**
   * 触发事件
   * 同步调用所有注册的回调函数，单个回调异常不影响其他回调
   * @param event 事件名称
   * @param data 事件数据（可选）
   */
  emit(event: string, data?: EventData): void {
    const callbacks = eventHub.get(event);
    if (callbacks) {
      callbacks.forEach(callback => {
        try {
          callback(data);
        } catch (error) {
          hilog.error(DOMAIN, TAG, 'emit error: %{public}s', String(error));
        }
      });
    }
  }

  /**
   * 清空所有状态
   * 清除三个页面的刷新标志和操作历史
   */
  clearAllState(): void {
    this.clearRefreshNeeded(AppStateKeys.HOME_REFRESH_NEEDED);
    this.clearRefreshNeeded(AppStateKeys.DETAIL_REFRESH_NEEDED);
    this.clearRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED);
    appStore.clearOperationHistory();
  }
}

export const appStateManager = AppStateManager.getInstance();
