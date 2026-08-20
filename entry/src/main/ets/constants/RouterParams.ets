/**
 * 路由参数接口定义文件
 * 所有页面跳转时传递的参数类型定义
 */

/**
 * 笔记详情页参数
 * @param id 笔记 ID（必填）
 * @param year 年份（可选，用于返回时刷新）
 * @param month 月份（可选，用于返回时刷新）
 */
export interface DetailRouteParams {
  id: number;
  year?: number;
  month?: number;
}

/**
 * 月份详情页参数
 * @param year 年份（必填）
 * @param month 月份（必填）
 * @param isAscending 排序方向，true 为正序（旧→新）
 * @param isBigCardMode 是否大卡片模式
 */
export interface MonthDetailRouteParams {
  year: number;
  month: number;
  isAscending?: boolean;
  isBigCardMode?: boolean;
}

/**
 * 编辑页参数
 * @param id 笔记 ID（编辑模式必填，新建模式不传）
 * @param mode 模式：'edit' 编辑，'create' 新建
 * @param date 新建时的默认日期（时间戳）
 */
export interface EditRouteParams {
  id?: number;
  mode?: string;
  date?: number;
}

/**
 * 名言编辑页参数
 * @param mode 模式：'edit' 编辑，'create' 新建
 * @param quoteId 名言 ID（编辑模式必填）
 */
export interface QuoteEditRouteParams {
  mode: string;
  quoteId?: number;
}
