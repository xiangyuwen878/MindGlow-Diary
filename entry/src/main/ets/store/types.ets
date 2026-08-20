/**
 * 状态管理类型定义
 */

export enum OperationType {
  CREATE = 'CREATE',
  UPDATE = 'UPDATE',
  DELETE = 'DELETE',
  IMPORT = 'IMPORT',
  EXPORT = 'EXPORT'
}

export interface EventData {
  operation: OperationType;
  dataId?: number;
}

/**
 * 应用状态键枚举
 * 用于标识三个页面的刷新需求：Home、Detail、Category
 */
export enum AppStateKeys {
  HOME_REFRESH_NEEDED = 'homeRefreshNeeded',
  DETAIL_REFRESH_NEEDED = 'detailRefreshNeeded',
  CATEGORY_REFRESH_NEEDED = 'categoryRefreshNeeded'
}

export interface AppState {
  refreshFlags: boolean[];
  selectedYear: number | null;
  searchKeyword: string;
  lastOperation: OperationType | null;
  lastOperationTime: number | null;
  operationHistory: EventData[];
}

export enum ActionType {
  SET_REFRESH_FLAG = 'SET_REFRESH_FLAG',
  CLEAR_REFRESH_FLAG = 'CLEAR_REFRESH_FLAG',
  RECORD_OPERATION = 'RECORD_OPERATION',
  CLEAR_OPERATION_HISTORY = 'CLEAR_OPERATION_HISTORY',
  SET_SELECTED_YEAR = 'SET_SELECTED_YEAR',
  SET_SEARCH_KEYWORD = 'SET_SEARCH_KEYWORD'
}

export interface Action {
  type: ActionType;
}

/**
 * 设置刷新标志的 Payload
 */
export interface SetRefreshFlagPayload {
  key: AppStateKeys;
}

export interface ClearRefreshFlagPayload {
  key: AppStateKeys;
}

export interface SetSelectedYearPayload {
  year: number | null;
}

export interface SetSearchKeywordPayload {
  keyword: string;
}

export interface SetRefreshFlagAction extends Action {
  type: ActionType.SET_REFRESH_FLAG;
  payload: SetRefreshFlagPayload;
}

export interface ClearRefreshFlagAction extends Action {
  type: ActionType.CLEAR_REFRESH_FLAG;
  payload: ClearRefreshFlagPayload;
}

export interface RecordOperationAction extends Action {
  type: ActionType.RECORD_OPERATION;
  payload: EventData;
}

export interface ClearOperationHistoryAction extends Action {
  type: ActionType.CLEAR_OPERATION_HISTORY;
}

export interface SetSelectedYearAction extends Action {
  type: ActionType.SET_SELECTED_YEAR;
  payload: SetSelectedYearPayload;
}

export interface SetSearchKeywordAction extends Action {
  type: ActionType.SET_SEARCH_KEYWORD;
  payload: SetSearchKeywordPayload;
}

export type AppAction = SetRefreshFlagAction | ClearRefreshFlagAction
  | RecordOperationAction | ClearOperationHistoryAction
  | SetSelectedYearAction | SetSearchKeywordAction;

/**
 * 根据 AppStateKeys 获取刷新标志位索引
 * @param key 状态键
 * @returns 索引（0=Home, 1=Detail, 2=Category），默认返回 0
 */
export function getRefreshFlagIndex(key: AppStateKeys): number {
  if (key === AppStateKeys.HOME_REFRESH_NEEDED) {
    return 0;
  }
  if (key === AppStateKeys.DETAIL_REFRESH_NEEDED) {
    return 1;
  }
  if (key === AppStateKeys.CATEGORY_REFRESH_NEEDED) {
    return 2;
  }
  return 0;
}
