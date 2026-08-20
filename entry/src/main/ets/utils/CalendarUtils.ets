/**
 * CalendarUtils — 日历纯计算工具
 * 职责：学习日历热力图所需的纯函数计算，不含任何组件状态与 UI
 * 使用方：CalendarComponent（学习日历热力图组件）
 */

import CommonConstants from '../constants/CommonConstants';
import { MonthData } from '../data/model/DataModel';

/**
 * 日历单元格数据
 * day: 日期（1-31），占位格为 0
 * count: 当日笔记数
 * color: 热力图颜色
 * isPlaceholder: 是否占位格
 */
export interface CalendarCellData {
  day: number;
  count: number;
  color: string;
  isPlaceholder: boolean;
}

/**
 * 计算某年某月的天数
 * @param year 年份
 * @param month 月份（1-12）
 * @returns 当月天数
 */
export function getDaysInMonth(year: number, month: number): number {
  const days = new Date(year, month, 0).getDate();
  console.info(`[Calendar] getDaysInMonth: year=${year}, month=${month}, days=${days}`);
  return days;
}

/**
 * 计算某月 1 号是星期几（0=周日）
 * @param year 年份
 * @param month 月份（1-12）
 * @returns 0-6，0 表示周日
 */
export function getFirstDayOfWeek(year: number, month: number): number {
  const date = new Date(year, month - 1, 1);
  const day = date.getDay();
  console.info(
    `[Calendar] getFirstDayOfWeek: year=${year}, month=${month}, date=${date.toISOString()}, getDay()=${day}`);
  return day;
}

/**
 * 根据笔记数量计算热力图等级（0-5）
 * @param count 当日笔记数
 * @returns 热力图等级
 */
export function getHeatLevel(count: number): number {
  if (count === 0) {
    return 0;
  }
  if (count === 1) {
    return 1;
  }
  if (count <= 3) {
    return 2;
  }
  if (count <= 5) {
    return 3;
  }
  if (count <= 9) {
    return 4;
  }
  return 5;
}

/**
 * 生成某月日历网格数据（含占位格，补足完整周）
 * @param year 年份
 * @param month 月份（1-12）
 * @param counts 每日笔记数映射（day -> count）
 * @returns 日历单元格数组（按行优先排列，每行 7 格）
 */
export function buildCellDataForMonth(year: number, month: number, counts: Map<number, number>): CalendarCellData[] {
  const daysInMonth = getDaysInMonth(year, month);
  const firstDay = getFirstDayOfWeek(year, month);
  console.info(
    `[Calendar] buildCellDataForMonth: year=${year}, month=${month}, daysInMonth=${daysInMonth}, firstDay=${firstDay}, totalCells=${firstDay +
      daysInMonth}`);
  const totalCells = firstDay + daysInMonth;
  const rows = Math.ceil(totalCells / 7);
  const result: CalendarCellData[] = [];

  for (let row = 0; row < rows; row++) {
    for (let col = 0; col < 7; col++) {
      const cellIndex = row * 7 + col;
      if (cellIndex < firstDay || cellIndex >= totalCells) {
        const placeholder: CalendarCellData = {
          day: 0,
          count: 0,
          color: '',
          isPlaceholder: true
        };
        result.push(placeholder);
      } else {
        const day = cellIndex - firstDay + 1;
        const count = counts.get(day) || 0;
        const level = getHeatLevel(count);
        const color = CommonConstants.CALENDAR_HEATMAP_COLORS[level];
        const cell: CalendarCellData = {
          day: day,
          count: count,
          color: color,
          isPlaceholder: false
        };
        result.push(cell);
      }
    }
  }
  return result;
}

/**
 * 计算网格行数（每行 7 格）
 * @param cellData 日历单元格数组
 * @returns 行数
 */
export function getRowCount(cellData: CalendarCellData[]): number {
  if (cellData.length === 0) {
    return 0;
  }
  return Math.ceil(cellData.length / 7);
}

/**
 * 生成行索引数组（0..count-1），用于 ForEach 渲染
 * @param count 行数
 * @returns 行索引数组
 */
export function generateRowIndices(count: number): number[] {
  const indices: number[] = [];
  for (let i = 0; i < count; i++) {
    indices.push(i);
  }
  return indices;
}

/**
 * 在可用月份列表中查找指定年月的索引
 * @param availableMonths 可用月份列表
 * @param year 年份
 * @param month 月份
 * @returns 索引，找不到返回 -1
 */
export function getMonthIndex(availableMonths: MonthData[], year: number, month: number): number {
  for (let i = 0; i < availableMonths.length; i++) {
    const m = availableMonths[i];
    if (m.year === year && m.month === month) {
      return i;
    }
  }
  return -1;
}
