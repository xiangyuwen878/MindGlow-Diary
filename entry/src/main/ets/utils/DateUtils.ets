/**
 * DateUtils — 日期解析/格式化/校验工具类
 *
 * 设计原则：
 * - 输入自由：支持 8 种格式
 * - 存储统一：日期零点毫秒时间戳
 * - 显示一致：YYYY-MM-DD 或 YYYY年M月D日
 * - 查询高效：按时间戳范围查询
 */

interface DateParseResult {
  year: number;
  month: number;
  day: number;
}

interface DateParts {
  year: number;
  month: number;
  day: number;
}

interface DateRange {
  start: number;
  end: number;
}

interface DateParseStrategy {
  match(input: string): boolean;

  parse(input: string): DateParseResult | null;
}

class ChineseDateStrategy implements DateParseStrategy {
  private readonly regex = /^(\d{4})年(\d{1,2})月(\d{1,2})日$/;

  match(input: string): boolean {
    return this.regex.test(input);
  }

  parse(input: string): DateParseResult | null {
    const m = this.regex.exec(input);
    if (!m) {
      return null;
    }
    const result: DateParseResult = { year: parseInt(m[1]), month: parseInt(m[2]), day: parseInt(m[3]) };
    return result;
  }
}

class DashDateStrategy implements DateParseStrategy {
  private readonly regex = /^(\d{4})-(\d{1,2})-(\d{1,2})$/;

  match(input: string): boolean {
    return this.regex.test(input);
  }

  parse(input: string): DateParseResult | null {
    const m = this.regex.exec(input);
    if (!m) {
      return null;
    }
    const result: DateParseResult = { year: parseInt(m[1]), month: parseInt(m[2]), day: parseInt(m[3]) };
    return result;
  }
}

class SlashDateStrategy implements DateParseStrategy {
  private readonly regex = /^(\d{4})\/(\d{1,2})\/(\d{1,2})$/;

  match(input: string): boolean {
    return this.regex.test(input);
  }

  parse(input: string): DateParseResult | null {
    const m = this.regex.exec(input);
    if (!m) {
      return null;
    }
    const result: DateParseResult = { year: parseInt(m[1]), month: parseInt(m[2]), day: parseInt(m[3]) };
    return result;
  }
}

class DotDateStrategy implements DateParseStrategy {
  private readonly regex = /^(\d{4})\.(\d{1,2})\.(\d{1,2})$/;

  match(input: string): boolean {
    return this.regex.test(input);
  }

  parse(input: string): DateParseResult | null {
    const m = this.regex.exec(input);
    if (!m) {
      return null;
    }
    const result: DateParseResult = { year: parseInt(m[1]), month: parseInt(m[2]), day: parseInt(m[3]) };
    return result;
  }
}

/**
 * 日期解析工具类
 * 职责：日期解析、格式化、范围计算、合法性校验
 */
export class DateUtils {
  private static strategies: DateParseStrategy[] = [
    new ChineseDateStrategy(),
    new DashDateStrategy(),
    new SlashDateStrategy(),
    new DotDateStrategy()
  ];

  /**
   * 解析 8 种日期格式 → 日期零点的毫秒时间戳
   */
  static parseToTimestamp(input: string): number {
    const trimmed = input.trim();
    for (let i = 0; i < DateUtils.strategies.length; i++) {
      const strategy = DateUtils.strategies[i];
      if (strategy.match(trimmed)) {
        const parts = strategy.parse(trimmed);
        if (parts) {
          if (!DateUtils.isCalendarValid(parts.year, parts.month, parts.day)) {
            return 0;
          }
          return new Date(parts.year, parts.month - 1, parts.day).getTime();
        }
      }
    }
    return 0;
  }

  /**
   * 时间戳格式化显示
   * @param timestamp 毫秒时间戳
   * @returns YYYY-MM-DD 格式字符串，无效时间戳返回空字符串
   */
  static formatToDisplay(timestamp: number): string {
    if (timestamp <= 0) {
      return '';
    }
    const date = new Date(timestamp);
    const year = date.getFullYear();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    return `${year}-${month}-${day}`;
  }

  /**
   * 时间戳 → "2025年6月7日"
   */
  static formatToChinese(timestamp: number): string {
    if (timestamp <= 0) {
      return '';
    }
    const date = new Date(timestamp);
    const year = date.getFullYear();
    const month = date.getMonth() + 1;
    const day = date.getDate();
    return `${year}年${month}月${day}日`;
  }

  /**
   * 时间戳 → { year, month, day }
   */
  static getYearMonthDay(timestamp: number): DateParts {
    const date = new Date(timestamp);
    const result: DateParts = {
      year: date.getFullYear(),
      month: date.getMonth() + 1,
      day: date.getDate()
    };
    return result;
  }

  /**
   * 校验输入是否为合法日期（含闰年判断）
   */
  static isValidDate(input: string): boolean {
    const trimmed = input.trim();
    for (let i = 0; i < DateUtils.strategies.length; i++) {
      const strategy = DateUtils.strategies[i];
      if (strategy.match(trimmed)) {
        const parts = strategy.parse(trimmed);
        if (parts) {
          return DateUtils.isCalendarValid(parts.year, parts.month, parts.day);
        }
      }
    }
    return false;
  }

  /**
   * 获取指定年月的起止时间戳（用于范围查询）
   */
  static getMonthRange(year: number, month: number): DateRange {
    const start = new Date(year, month - 1, 1).getTime();
    const end = month === 12
      ? new Date(year + 1, 0, 1).getTime()
      : new Date(year, month, 1).getTime();
    const result: DateRange = { start: start, end: end };
    return result;
  }

  /**
   * 获取指定年份的起止时间戳
   * 用于 SQL 范围查询
   * @param year 年份
   * @returns 包含 start、end 时间戳的对象
   */
  static getYearRange(year: number): DateRange {
    const start = new Date(year, 0, 1).getTime();
    const end = new Date(year + 1, 0, 1).getTime();
    const result: DateRange = { start: start, end: end };
    return result;
  }

  private static isCalendarValid(year: number, month: number, day: number): boolean {
    if (year < 1900 || year > 2100) {
      return false;
    }
    if (month < 1 || month > 12) {
      return false;
    }
    if (day < 1) {
      return false;
    }

    const isLeap = (year % 4 === 0 && year % 100 !== 0) || (year % 400 === 0);
    const daysInMonth = [31, isLeap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    return day <= daysInMonth[month - 1];
  }
}
