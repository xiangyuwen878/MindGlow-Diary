/**
 * AppStore — 全局状态管理中心
 * 职责：单例状态容器，管理应用全局状态，提供订阅/通知机制
 *
 * 使用方：所有页面和服务通过 appStore 单例访问状态
 * 关联文件：reducer.ets（状态更新逻辑）、types.ets（类型定义）
 */

import {
  AppState,
  AppAction,
  ActionType,
  AppStateKeys,
  EventData,
  OperationType,
  SetRefreshFlagPayload,
  ClearRefreshFlagPayload,
  getRefreshFlagIndex
} from './types';
import { appReducer } from './reducer';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'AppStore';

export function cloneArray<T>(src: T[]): T[] {
  const result: T[] = [];
  for (let i = 0; i < src.length; i++) {
    result.push(src[i]);
  }
  return result;
}

export class AppStore {
  private static instance: AppStore;
  private state: AppState;
  private listeners: Set<(state: AppState) => void>;

  private constructor() {
    this.state = {
      refreshFlags: [false, false, false],
      selectedYear: null,
      searchKeyword: '',
      lastOperation: null,
      lastOperationTime: null,
      operationHistory: []
    };
    this.listeners = new Set();
  }

  public static getInstance(): AppStore {
    if (!AppStore.instance) {
      AppStore.instance = new AppStore();
    }
    return AppStore.instance;
  }

  /**
   * 获取当前状态快照
   * 返回状态的深拷贝，防止外部直接修改内部状态
   * @returns 当前状态的副本
   */
  public getState(): AppState {
    const state: AppState = {
      refreshFlags: cloneArray(this.state.refreshFlags),
      selectedYear: this.state.selectedYear,
      searchKeyword: this.state.searchKeyword,
      lastOperation: this.state.lastOperation,
      lastOperationTime: this.state.lastOperationTime,
      operationHistory: cloneArray(this.state.operationHistory)
    };
    return state;
  }

  public dispatch(action: AppAction): void {
    hilog.info(DOMAIN, TAG, 'dispatch: action=%{public}s', action.type);
    this.state = appReducer(this.state, action);
    this.notifyListeners();
  }

  public subscribe(listener: (state: AppState) => void): () => void {
    this.listeners.add(listener);
    listener(this.getState());
    return () => {
      this.listeners.delete(listener);
    };
  }

  private notifyListeners(): void {
    this.listeners.forEach((listener: (state: AppState) => void) => {
      try {
        listener(this.getState());
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'notifyListeners failed: %{public}s', String(error));
      }
    });
  }

  /**
   * 设置页面刷新标志
   * 对应 ActionType.SET_REFRESH_FLAG
   * @param key 页面标识键
   */
  public setRefreshNeeded(key: AppStateKeys): void {
    const payload: SetRefreshFlagPayload = { key: key };
    this.dispatch({ type: ActionType.SET_REFRESH_FLAG, payload: payload });
  }

  public clearRefreshNeeded(key: AppStateKeys): void {
    const payload: ClearRefreshFlagPayload = { key: key };
    this.dispatch({ type: ActionType.CLEAR_REFRESH_FLAG, payload: payload });
  }

  public getRefreshNeeded(key: AppStateKeys): boolean {
    const idx = getRefreshFlagIndex(key);
    return this.state.refreshFlags[idx];
  }

  public recordOperation(operation: OperationType, dataId?: number): void {
    const payload: EventData = { operation: operation, dataId: dataId };
    this.dispatch({ type: ActionType.RECORD_OPERATION, payload: payload });
  }

  public clearOperationHistory(): void {
    this.dispatch({ type: ActionType.CLEAR_OPERATION_HISTORY });
  }

  /**
   * 获取最近一次操作类型
   * @returns 操作类型，无记录时返回 null
   */
  public getLastOperation(): OperationType | null {
    return this.state.lastOperation;
  }

  /**
   * 获取操作历史列表
   * 返回历史记录的副本，防止外部修改内部状态
   * @returns 操作历史数组，按时间倒序排列
   */
  public getOperationHistory(): EventData[] {
    return cloneArray(this.state.operationHistory);
  }

  public setSelectedYear(year: number | null): void {
    this.dispatch({ type: ActionType.SET_SELECTED_YEAR, payload: { year: year } });
  }

  public getSelectedYear(): number | null {
    return this.state.selectedYear;
  }

  public setSearchKeyword(keyword: string): void {
    this.dispatch({ type: ActionType.SET_SEARCH_KEYWORD, payload: { keyword: keyword } });
  }

  /**
   * 获取当前搜索关键词
   * @returns 当前搜索关键词
   */
  public getSearchKeyword(): string {
    return this.state.searchKeyword;
  }
}

export const appStore = AppStore.getInstance();
