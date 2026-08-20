/**
 * ExportImportService — 导入导出服务
 * 职责：导入导出流程编排、数据校验、冲突检测与处理
 *
 * 使用方：ImportExportComponent（导入导出组件）
 * 初始化：单例模式，首次调用 getInstance() 时创建
 */

import {
  Memo,
  ImportMemoData,
  ImportResult,
  ConflictMemo,
  ExportQuoteData,
  ExportDataResult
} from '../data/model/DataModel';
import { MemoService } from './MemoService';
import { QuoteService } from './QuoteService';
import { ColorUtils } from '../utils/ColorUtils';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { appStateManager } from '../utils/AppStateManager';
import { OperationType } from '../store/types';

const DOMAIN = 0x0000;
const TAG = 'ExportImportService';

export class ExportImportService {
  private static instance: ExportImportService;
  private memoService: MemoService;
  private quoteService: QuoteService;

  private constructor() {
    this.memoService = MemoService.getInstance();
    this.quoteService = QuoteService.getInstance();
  }

  public static getInstance(): ExportImportService {
    if (!ExportImportService.instance) {
      ExportImportService.instance = new ExportImportService();
    }
    return ExportImportService.instance;
  }

  public async exportData(exportAll: boolean, selectedYear: string | null,
    includeQuotes: boolean = false): Promise<ExportDataResult> {
    try {
      let memos: Memo[] = [];
      let quotes: ExportQuoteData[] = [];

      if (exportAll) {
        memos = await this.memoService.getAllMemos();
      } else if (selectedYear) {
        memos = await this.memoService.getMemosByYear(parseInt(selectedYear));
      }

      if (includeQuotes) {
        const allQuotes = await this.quoteService.getAllQuotes(true);
        const quoteData: ExportQuoteData[] = [];
        for (const q of allQuotes) {
          const ed: ExportQuoteData = { content: q.content, author: q.author };
          quoteData.push(ed);
        }
        quotes = quoteData;
      }

      const result: ExportDataResult = { memos: memos, quotes: quotes };
      return result;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'exportData failed: %{public}s', String(error));
      const emptyResult: ExportDataResult = { memos: [], quotes: [] };
      return emptyResult;
    }
  }

  public async importData(memos: ImportMemoData[]): Promise<ImportResult> {
    let imported = 0;
    let failed = 0;

    for (const memoData of memos) {
      try {
        if (!this.validateMemoData(memoData)) {
          failed++;
          continue;
        }

        let recordDate = memoData.recordDate;
        if (recordDate <= 0 || recordDate > 4102444800000) {
          recordDate = new Date(new Date().getFullYear(), new Date().getMonth(), new Date().getDate()).getTime();
        }

        const conflict = await this.checkMemoExists(memoData);
        if (conflict) {
          failed++;
          continue;
        }

        const color = ColorUtils.getRandomColor();
        const id = await this.memoService.insertMemo(
          memoData.title,
          memoData.summary || '',
          memoData.content,
          recordDate,
          color
        );
        if (id > 0) {
          imported++;
        } else {
          failed++;
        }
      } catch (e) {
        failed++;
        hilog.error(DOMAIN, TAG, 'importData row failed: %{public}s', String(e));
      }
    }

    if (imported > 0) {
      appStateManager.recordOperation(OperationType.IMPORT);
    }

    return { imported, failed };
  }

  public async importQuotes(quotes: ExportQuoteData[]): Promise<ImportResult> {
    let imported = 0;
    let failed = 0;

    for (const q of quotes) {
      try {
        if (!q.content || typeof q.content !== 'string') {
          failed++;
          continue;
        }
        const exists = await this.quoteService.quoteExistsByContent(q.content);
        if (exists) {
          continue;
        }
        const id = await this.quoteService.insertQuote(q.content, q.author || '');
        if (id > 0) {
          imported++;
        } else {
          failed++;
        }
      } catch (e) {
        failed++;
        hilog.error(DOMAIN, TAG, 'importQuotes row failed: %{public}s', String(e));
      }
    }

    return { imported, failed };
  }

  public async checkMemoExists(memoData: ImportMemoData): Promise<ConflictMemo | null> {
    try {
      // 先按标题、记录日期、内容查找冲突
      const existing = await this.memoService.findMemoByTitleDateContent(
        memoData.title,
        memoData.recordDate,
        memoData.content
      );
      if (existing) {
        return { memo: memoData, existingId: existing.id, existingMemo: existing };
      }

      // 再按 ID 查找冲突
      if (memoData.id !== undefined) {
        const byId = await this.memoService.getMemoById(memoData.id);
        if (byId) {
          return { memo: memoData, existingId: byId.id, existingMemo: byId };
        }
      }

      return null;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'checkMemoExists failed: %{public}s', String(error));
      return null;
    }
  }

  /**
   * 验证导入的笔记数据是否合法
   * 校验规则：标题非空且长度≤100，内容非空且长度≤10000，记录日期为数字
   * @param memoData 待验证的笔记数据
   * @returns true 表示数据合法，false 表示数据非法
   */
  public validateMemoData(memoData: ImportMemoData): boolean {
    if (!memoData.title || typeof memoData.title !== 'string' || memoData.title.length > 100) {
      return false;
    }
    if (!memoData.content || typeof memoData.content !== 'string' || memoData.content.length > 10000) {
      return false;
    }
    if (typeof memoData.recordDate !== 'number') {
      return false;
    }
    return true;
  }
}
