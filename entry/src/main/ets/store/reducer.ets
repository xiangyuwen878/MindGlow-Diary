/**
 * 状态管理reducer
 */

import { AppState, AppAction, ActionType, EventData, getRefreshFlagIndex } from './types';
import { cloneArray } from './store';

export const initialState: AppState = {
  refreshFlags: [false, false, false],
  selectedYear: null,
  searchKeyword: '',
  lastOperation: null,
  lastOperationTime: null,
  operationHistory: []
};

/**
 * 应用状态 Reducer
 * 纯函数，根据当前状态和 Action 返回新状态
 * @param state 当前状态，默认值为 initialState
 * @param action 动作对象，包含 type 和 payload
 * @returns 新的状态对象
 */
export function appReducer(state: AppState = initialState, action: AppAction): AppState {
  switch (action.type) {
    case ActionType.SET_REFRESH_FLAG: {
      const newFlags = cloneArray(state.refreshFlags);
      const idx = getRefreshFlagIndex(action.payload.key);
      newFlags[idx] = true;
      return {
        refreshFlags: newFlags,
        selectedYear: state.selectedYear,
        searchKeyword: state.searchKeyword,
        lastOperation: state.lastOperation,
        lastOperationTime: state.lastOperationTime,
        operationHistory: state.operationHistory
      };
    }
    case ActionType.CLEAR_REFRESH_FLAG: {
      const newFlags = cloneArray(state.refreshFlags);
      const idx = getRefreshFlagIndex(action.payload.key);
      newFlags[idx] = false;
      return {
        refreshFlags: newFlags,
        selectedYear: state.selectedYear,
        searchKeyword: state.searchKeyword,
        lastOperation: state.lastOperation,
        lastOperationTime: state.lastOperationTime,
        operationHistory: state.operationHistory
      };
    }
    case ActionType.RECORD_OPERATION: {
      const eventData: EventData = action.payload;
      const newHistory: EventData[] = [eventData];
      for (let i = 0; i < state.operationHistory.length && i < 49; i++) {
        newHistory.push(state.operationHistory[i]);
      }
      return {
        refreshFlags: state.refreshFlags,
        selectedYear: state.selectedYear,
        searchKeyword: state.searchKeyword,
        lastOperation: eventData.operation,
        lastOperationTime: Date.now(),
        operationHistory: newHistory
      };
    }
    case ActionType.CLEAR_OPERATION_HISTORY:
      return {
        refreshFlags: state.refreshFlags,
        selectedYear: state.selectedYear,
        searchKeyword: state.searchKeyword,
        lastOperation: state.lastOperation,
        lastOperationTime: state.lastOperationTime,
        operationHistory: []
      };
    case ActionType.SET_SELECTED_YEAR:
      return {
        refreshFlags: state.refreshFlags,
        selectedYear: action.payload.year,
        searchKeyword: state.searchKeyword,
        lastOperation: state.lastOperation,
        lastOperationTime: state.lastOperationTime,
        operationHistory: state.operationHistory
      };
    case ActionType.SET_SEARCH_KEYWORD:
      return {
        refreshFlags: state.refreshFlags,
        selectedYear: state.selectedYear,
        searchKeyword: action.payload.keyword,
        lastOperation: state.lastOperation,
        lastOperationTime: state.lastOperationTime,
        operationHistory: state.operationHistory
      };
    default:
      return state;
  }
}
