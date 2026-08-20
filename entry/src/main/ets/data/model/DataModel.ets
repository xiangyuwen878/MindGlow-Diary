/**
 * 数据模型定义
 * 所有实体类、DTO、接口统一在此定义，DAO/Service/UI 统一引用
 */

// ============================================
// 数据库行数据接口
// ============================================

interface MemoRow {
  id: number;
  recordDate: number;
  title: string;
  summary: string;
  content: string;
  createTime: number;
  updateTime: number;
  lastViewTime: number;
  cardColor: string;
}

interface QuoteRow {
  id: number;
  content: string;
  author: string;
  createTime: number;
}

// ============================================
// 数据实体类
// ============================================

/**
 * 笔记实体类
 * 对应 memo_data 表，包含笔记的所有字段
 */
export class Memo {
  id: number;
  recordDate: number;
  title: string;
  summary: string;
  content: string;
  createTime: number;
  updateTime: number;
  lastViewTime: number;
  cardColor: string;

  constructor(
    id: number = 0,
    recordDate: number = 0,
    title: string = '',
    summary: string = '',
    content: string = '',
    createTime: number = Date.now(),
    updateTime: number = Date.now(),
    lastViewTime: number = Date.now(),
    cardColor: string = '#FFD1DC'
  ) {
    this.id = id;
    this.recordDate = recordDate;
    this.title = title;
    this.summary = summary;
    this.content = content;
    this.createTime = createTime;
    this.updateTime = updateTime;
    this.lastViewTime = lastViewTime;
    this.cardColor = cardColor;
  }

  toString(): string {
    return `Memo{id=${this.id}, title='${this.title}', recordDate=${this.recordDate}}`;
  }

  static fromRow(row: MemoRow): Memo {
    return new Memo(
      row.id,
      row.recordDate,
      row.title,
      row.summary,
      row.content,
      row.createTime,
      row.updateTime,
      row.lastViewTime ?? Date.now(),
      row.cardColor ?? '#FFD1DC'
    );
  }

  toRow(): MemoRow {
    return {
      id: this.id,
      recordDate: this.recordDate,
      title: this.title,
      summary: this.summary,
      content: this.content,
      createTime: this.createTime,
      updateTime: this.updateTime,
      lastViewTime: this.lastViewTime,
      cardColor: this.cardColor
    };
  }
}

/**
 * 名言实体类
 * 对应 quotes 表，包含名言内容和作者
 */
export class Quote {
  id: number;
  content: string;
  author: string;
  createTime: number;

  constructor(id: number = 0, content: string = '', author: string = '', createTime: number = Date.now()) {
    this.id = id;
    this.content = content;
    this.author = author;
    this.createTime = createTime;
  }

  toString(): string {
    return `Quote{id=${this.id}, content='${this.content.substring(0, 20)}...', author='${this.author}'}`;
  }

  static fromRow(row: QuoteRow): Quote {
    return new Quote(row.id, row.content, row.author ?? '', row.createTime ?? Date.now());
  }

  /**
   * 将 Quote 转换为数据库行数据
   * @returns 数据库行数据
   */
  toRow(): QuoteRow {
    return {
      id: this.id,
      content: this.content,
      author: this.author,
      createTime: this.createTime
    };
  }
}

// ============================================
// DTO 接口（DAO/Service 参数）
// ============================================

export interface MemoCreate {
  title: string;
  summary: string;
  content: string;
  recordDate: number;
  cardColor: string;
}

/**
 * 笔记更新 DTO
 * 用于更新笔记时传递数据，所有字段均为可选，仅更新传入的字段
 */
export interface MemoUpdate {
  title?: string;
  summary?: string;
  content?: string;
  recordDate?: number;
  cardColor?: string;
}

export interface YearCount {
  year: string;
  count: number;
}

export interface MonthCount {
  month: number;
  count: number;
}

/**
 * 年月数据 DTO
 * 用于标识有笔记数据的年月
 */
export interface MonthData {
  year: number;
  month: number;
}

export interface HomePageData {
  latestMemo: Memo | null;
  recentlyViewedMemo: Memo | null;
}

/**
 * 笔记列表项 DTO（UI 展示用）
 * 用于月份详情页列表与 NoteListComponent 渲染
 */
export interface NoteItem {
  id: number;
  title: string;
  content: string;
  date: string;
  color: string;
  summary: string;
}

/**
 * 学习统计数据 DTO（首页看板）
 * totalNotes: 总笔记数
 * weeklyNew: 本周新增
 * consecutiveDays: 连续打卡天数
 */
export interface StatsData {
  totalNotes: number;
  weeklyNew: number;
  consecutiveDays: number;
}

// ============================================
// 导入导出相关接口
// ============================================

export interface ExportData {
  version: string;
  appVersion: string;
  exportTime: number;
  data: Memo[];
  quotes?: ExportQuoteData[];
}

/**
 * 导出名言数据 DTO
 * 用于导出名言内容（不包含 ID 和时间戳）
 */
export interface ExportQuoteData {
  content: string;
  author: string;
}

export interface ExportDataResult {
  memos: Memo[];
  quotes: ExportQuoteData[];
}

export interface ImportMemoData {
  id?: number;
  title: string;
  summary: string;
  content: string;
  recordDate: number;
  createTime?: number;
  updateTime?: number;
}

export interface ImportData {
  version: string;
  appVersion: string;
  exportTime: number;
  data: ImportMemoData[];
  quotes?: ExportQuoteData[];
}

export interface ImportResult {
  imported: number;
  failed: number;
}

/**
 * 冲突笔记 DTO
 * 用于导入时记录与已有数据冲突的笔记信息
 */
export interface ConflictMemo {
  memo: ImportMemoData;
  existingId: number;
  existingMemo?: Memo;
}
