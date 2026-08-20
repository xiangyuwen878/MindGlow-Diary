/**
 * ImportExportComponent — 导入导出组件
 * 职责：提供数据导入导出功能，支持备份管理和冲突处理
 *
 * 使用方：HomePage 数据管理入口
 * 初始化：由调用方通过 @State 控制显示隐藏，通过回调接收操作结果
 */

import CommonConstants from '../../constants/CommonConstants';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { promptAction } from '@kit.ArkUI';
import { picker } from '@kit.CoreFileKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import {
  Memo,
  ImportMemoData,
  ImportData,
  ConflictMemo,
  ImportResult,
  ExportQuoteData,
  ExportDataResult,
  YearCount
} from '../../data/model/DataModel';
import { SettingDAO } from '../../data/database/SettingDAO';
import { ExportImportService } from '../../services/ExportImportService';
import { MemoService } from '../../services/MemoService';
import { CategoryService } from '../../services/CategoryService';
import { appStateManager, OperationType } from '../../utils/AppStateManager';
import { DateUtils } from '../../utils/DateUtils';

const DOMAIN = 0x0000;
const TAG = 'ImportExportComponent';

const SETTING_AUTO_BACKUP_ENABLED = 'auto_backup_enabled';
const SETTING_AUTO_BACKUP_FREQUENCY = 'auto_backup_frequency';

function bufferToString(buffer: ArrayBuffer): string {
  const uint8Array = new Uint8Array(buffer);
  const decoder = new util.TextDecoder('utf-8');
  return decoder.decodeWithStream(uint8Array);
}

/**
 * 导入导出组件
 * 职责：提供数据导入导出功能，支持备份管理和冲突处理
 */
@Component
export struct ImportExportComponent {
  /** 管理菜单显示状态 */
  @State isManageMenuVisible: boolean = false;
  /** 导出中状态 */
  @State isExporting: boolean = false;
  /** 导入中状态 */
  @State isImporting: boolean = false;
  /** 导出进度（0-100） */
  @State exportProgress: number = 0;
  /** 导入进度（0-100） */
  @State importProgress: number = 0;
  /** 冲突弹窗显示状态 */
  @State showConflictDialog: boolean = false;
  /** 冲突笔记列表 */
  @State conflictMemos: ConflictMemo[] = [];
  /** 当前处理冲突索引 */
  @State currentConflictIndex: number = 0;
  /** 导出选项弹窗显示状态 */
  @State showExportOptions: boolean = false;
  /** 是否导出全部数据 */
  @State exportAll: boolean = true;
  /** 选中的导出年份（exportAll=false 时使用） */
  @State selectedYear: string | null = null;
  /** 是否同时导出名言 */
  @State exportQuotes: boolean = false;
  /** 可选年份列表 */
  @State availableYears: string[] = [];
  /** 设置弹窗显示状态 */
  @State isSettingsVisible: boolean = false;
  /** 自动备份开关 */
  @State autoBackupEnabled: boolean = false;
  /** 自动备份频率 */
  @State autoBackupFrequency: string = 'weekly';
  /** 当前处理冲突项 */
  @State currentConflict: ConflictMemo | null = null;
  /** 冲突处理中状态 */
  @State isProcessingConflict: boolean = false;
  /** 用户解决后的笔记列表 */
  private resolvedMemos: ImportMemoData[] = [];
  private exportImportService: ExportImportService = ExportImportService.getInstance();
  private memoService: MemoService = MemoService.getInstance();
  private categoryService: CategoryService = CategoryService.getInstance();
  context: common.Context | null = null;
  /** 数据变更后由页面刷新数据（首页 loadData） */
  loadDataCallback: () => void = (): void => {
  };
  /** 关闭组件（页面隐藏管理菜单） */
  onCloseCallback: () => void = (): void => {
  };

  private safeShowToast(message: string): void {
    try {
      promptAction.showToast({ message, duration: 3000 });
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'safeShowToast failed');
    }
  }

  /**
   * 加载可选导出年份列表
   * @returns 有数据的年份数组
   */
  private async loadAvailableYears(): Promise<string[]> {
    try {
      const yearsWithCount: YearCount[] = await this.categoryService.getYearsWithCount();
      return yearsWithCount.map((item: YearCount): string => item.year);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'loadAvailableYears failed: %{public}s', String(error));
      return [];
    }
  }

  /**
   * 打开导出选项
   * 加载可用年份列表，展示导出选项弹窗
   */
  private async exportData() {
    try {
      this.isManageMenuVisible = false;
      this.availableYears = await this.loadAvailableYears();
      this.exportAll = true;
      this.selectedYear = null;
      this.showExportOptions = true;
    } catch (error) {
      this.safeShowToast('导出失败');
    }
  }

  /**
   * 执行导出
   * 根据选项导出笔记/名言为 JSON 文件，通过系统保存面板保存
   * @param exportAll 是否导出全部数据
   * @param selectedYear 指定年份（exportAll=false 时使用）
   */
  private async executeExport(exportAll: boolean, selectedYear: string | null) {
    try {
      this.exportProgress = 10;

      let memos: Memo[] = [];
      let quotes: ExportQuoteData[] = [];
      try {
        const result = await this.exportImportService.exportData(exportAll, selectedYear, this.exportQuotes);
        memos = result.memos;
        quotes = result.quotes || [];
      } catch (callbackError) {
        this.safeShowToast('导出失败：数据获取异常');
        return;
      }

      if ((!Array.isArray(memos) || memos.length === 0) && quotes.length === 0) {
        this.safeShowToast('没有数据可导出');
        this.isExporting = false;
        this.exportProgress = 0;
        this.showExportOptions = false;
        return;
      }

      this.exportProgress = 40;

      const exportDataValue: ImportData = {
        version: '1.0',
        appVersion: '1.0.0',
        exportTime: Date.now(),
        data: memos.map((memo: Memo): ImportMemoData => ({
          id: memo.id,
          title: memo.title,
          summary: memo.summary,
          content: memo.content,
          recordDate: memo.recordDate,
          createTime: memo.createTime,
          updateTime: memo.updateTime
        }))
      };

      if (quotes.length > 0) {
        exportDataValue.quotes = quotes;
      }

      this.exportProgress = 60;
      const jsonContent = JSON.stringify(exportDataValue, null, 2);

      const now = new Date();
      const timestamp = `${now.getFullYear()}${String(now.getMonth() + 1).padStart(2, '0')}${String(now.getDate())
        .padStart(2, '0')}_${String(now.getHours()).padStart(2, '0')}${String(now.getMinutes())
        .padStart(2, '0')}${String(now.getSeconds()).padStart(2, '0')}`;
      const fileName = `MemoBackup_${timestamp}.json`;
      const documentSaveOptions = new picker.DocumentSaveOptions();
      documentSaveOptions.newFileNames = [fileName];

      if (!this.context) {
        this.safeShowToast('导出失败：应用上下文不可用');
        this.isExporting = false;
        this.exportProgress = 0;
        this.showExportOptions = false;
        return;
      }

      const documentViewPicker = new picker.DocumentViewPicker(this.context);
      let uris: string[] = [];
      try {
        uris = await documentViewPicker.save(documentSaveOptions);
      } catch (e) {
        this.isExporting = false;
        this.exportProgress = 0;
        this.showExportOptions = false;
        return;
      }

      if (uris.length > 0) {
        let file: fs.File | null = null;
        try {
          file = fs.openSync(uris[0], fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE);
          fs.writeSync(file.fd, jsonContent);
          fs.closeSync(file);
          this.exportProgress = 100;
          appStateManager.recordOperation(OperationType.EXPORT);
          const totalMsg = quotes.length > 0
            ? `导出成功！共导出 ${memos.length} 条笔记和 ${quotes.length} 条名言`
            : `导出成功！共导出 ${memos.length} 条笔记`;
          this.safeShowToast(totalMsg);
        } catch (e) {
          if (file) {
            try {
              fs.closeSync(file);
            } catch {
            }
          }
          this.safeShowToast('文件写入失败');
        }
      } else {
        this.safeShowToast('取消导出');
      }

      this.isExporting = false;
      this.showExportOptions = false;
    } catch (error) {
      this.safeShowToast('导出失败');
      this.isExporting = false;
      this.exportProgress = 0;
      this.showExportOptions = false;
    }
  }

  /**
   * 导入数据
   * 选择 JSON 文件，解析后导入笔记和名言，检测冲突并处理
   */
  private async importData() {
    let jsonContent: string = '';
    let file: fs.File | null = null;

    try {
      this.isImporting = true;
      this.importProgress = 0;
      this.isManageMenuVisible = false;

      if (!this.context) {
        this.safeShowToast('获取应用上下文失败');
        this.isImporting = false;
        return;
      }

      const documentSelectOptions = new picker.DocumentSelectOptions();
      documentSelectOptions.fileSuffixFilters = ['.json'];
      documentSelectOptions.maxSelectNumber = 1;

      const documentViewPicker = new picker.DocumentViewPicker(this.context);
      let uris: string[] = [];
      try {
        uris = await documentViewPicker.select(documentSelectOptions);
      } catch (e) {
        this.isImporting = false;
        return;
      }

      if (uris.length === 0) {
        this.safeShowToast('未选择文件');
        this.isImporting = false;
        return;
      }

      this.importProgress = 20;
      const uri = uris[0];

      let buffer: ArrayBuffer;
      try {
        file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
        if (!file || !file.fd) {
          throw new Error('文件句柄无效');
        }
        buffer = new ArrayBuffer(10 * 1024 * 1024);
        const bytesRead = fs.readSync(file.fd, buffer);

        if (bytesRead === 0) {
          this.safeShowToast('文件为空');
          this.isImporting = false;
          fs.closeSync(file);
          return;
        }

        if (bytesRead > 10 * 1024 * 1024) {
          this.safeShowToast('文件过大，无法导入');
          this.isImporting = false;
          fs.closeSync(file);
          return;
        }

        fs.closeSync(file);
        file = null;
        const actualBuffer = buffer.slice(0, bytesRead);
        jsonContent = bufferToString(actualBuffer);
      } catch (fileErr) {
        if (file) {
          try {
            fs.closeSync(file);
          } catch {
          }
        }
        this.safeShowToast('文件读取失败');
        this.isImporting = false;
        return;
      }

      this.importProgress = 40;

      let importData: ImportData;
      try {
        importData = JSON.parse(jsonContent) as ImportData;
      } catch (e) {
        this.safeShowToast('文件格式错误：无效的JSON格式');
        this.isImporting = false;
        return;
      }

      if (!importData.data || !Array.isArray(importData.data)) {
        this.safeShowToast('文件格式错误：缺少data字段');
        this.isImporting = false;
        return;
      }

      const validMemos: ImportMemoData[] = [];
      for (const memoData of importData.data) {
        // 统一走 ExportImportService 的校验规则（含长度限制），与导入实际执行的校验保持一致
        if (this.exportImportService.validateMemoData(memoData)) {
          validMemos.push(memoData);
        }
      }

      if (validMemos.length === 0) {
        this.safeShowToast('没有有效的数据可导入');
        this.isImporting = false;
        return;
      }

      this.importProgress = 60;

      const conflicts: ConflictMemo[] = [];
      const newMemos: ImportMemoData[] = [];

      for (const memoData of validMemos) {
        const existingMemo = await this.checkMemoExists(memoData);
        if (existingMemo) {
          conflicts.push({ memo: memoData, existingId: existingMemo.id, existingMemo });
        } else {
          newMemos.push(memoData);
        }
      }

      this.importProgress = 80;

      let importedCount = 0;
      if (newMemos.length > 0) {
        const result = await this.exportImportService.importData(newMemos);
        importedCount = result.imported;
      }

      let importedQuotes = 0;
      if (importData.quotes && importData.quotes.length > 0) {
        const quoteResult = await this.exportImportService.importQuotes(importData.quotes);
        importedQuotes = quoteResult.imported;
      }

      if (conflicts.length > 0) {
        this.conflictMemos = conflicts;
        this.currentConflictIndex = 0;
        this.showConflictDialog = true;
        this.updateCurrentConflict();
      } else {
        this.importProgress = 100;
        this.loadDataCallback();
        const quoteMsg = importedQuotes > 0
          ? `，${importedQuotes} 条名言`
          : '';
        this.safeShowToast(`导入成功！共导入 ${importedCount} 条笔记${quoteMsg}`);
      }
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'importData failed: %{public}s', msg);
      this.safeShowToast('导入失败');
      this.isImporting = false;
      this.importProgress = 0;
      this.resolvedMemos = [];
    }
  }

  /**
   * 检查导入数据是否与现有笔记冲突
   * @param memoData 待导入的笔记数据
   * @returns 冲突的现有笔记，无冲突时返回 null
   */
  private async checkMemoExists(memoData: ImportMemoData): Promise<Memo | null> {
    try {
      const conflict = await this.exportImportService.checkMemoExists(memoData);
      return conflict && conflict.existingMemo ? conflict.existingMemo : null;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'checkMemoExists failed: %{public}s', String(e));
      return null;
    }
  }

  /**
   * 更新当前冲突项
   * 根据 currentConflictIndex 更新 currentConflict 状态
   */
  private updateCurrentConflict() {
    if (this.showConflictDialog && this.conflictMemos.length > 0 &&
      this.currentConflictIndex < this.conflictMemos.length) {
      this.currentConflict = this.conflictMemos[this.currentConflictIndex];
    } else {
      this.currentConflict = null;
    }
  }

  /**
   * 打开设置弹窗
   * 隐藏主菜单，加载备份设置后展示设置面板
   */
  private async showSettings() {
    this.isManageMenuVisible = false;
    await this.loadBackupSettings();
    this.isSettingsVisible = true;
  }

  /**
   * 加载备份设置
   * 从 SettingDAO 读取自动备份开关和频率
   */
  private async loadBackupSettings() {
    try {
      const settingDAO = SettingDAO.getInstance();
      const enabledStr = await settingDAO.getSetting(SETTING_AUTO_BACKUP_ENABLED, 'false');
      const frequencyStr = await settingDAO.getSetting(SETTING_AUTO_BACKUP_FREQUENCY, 'weekly');
      this.autoBackupEnabled = enabledStr === 'true';
      this.autoBackupFrequency = frequencyStr;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'loadBackupSettings failed');
    }
  }

  /**
   * 保存设置
   * 将自动备份开关和频率写入 SettingDAO，并验证写入结果
   */
  private async saveSettings() {
    try {
      const settingDAO = SettingDAO.getInstance();
      await settingDAO.saveSetting(SETTING_AUTO_BACKUP_ENABLED, String(this.autoBackupEnabled));
      await settingDAO.saveSetting(SETTING_AUTO_BACKUP_FREQUENCY, this.autoBackupFrequency);
      const verifyEnabled = await settingDAO.getSetting(SETTING_AUTO_BACKUP_ENABLED, '');
      if (verifyEnabled === '') {
        this.safeShowToast('设置保存失败：数据库未就绪');
      } else {
        this.safeShowToast('设置已保存');
      }
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'saveSettings failed: %{public}s', String(e));
      this.safeShowToast('设置保存失败');
    }
    this.isSettingsVisible = false;
  }

  /**
   * 处理下一条冲突
   * 推进到下一个冲突项，全部处理完成后导入已解决的笔记
   */
  private async nextConflict() {
    if (this.currentConflictIndex < this.conflictMemos.length - 1) {
      this.currentConflictIndex++;
      this.currentConflict = this.conflictMemos[this.currentConflictIndex];
    } else {
      this.showConflictDialog = false;
      this.conflictMemos = [];
      this.currentConflictIndex = 0;
      this.currentConflict = null;
      await this.finalizeImportWithResolvedMemos();
    }
  }

  /**
   * 导入已解决的冲突笔记
   * 将用户处理后的 resolvedMemos 批量导入，并刷新页面数据
   */
  private async finalizeImportWithResolvedMemos() {
    let resolvedCount = 0;
    if (this.resolvedMemos.length > 0) {
      try {
        const result = await this.exportImportService.importData(this.resolvedMemos);
        resolvedCount = result.imported;
      } catch (e) {
        hilog.error(DOMAIN, TAG, 'finalizeImportWithResolvedMemos failed: %{public}s', String(e));
      }
      this.resolvedMemos = [];
    }
    this.importProgress = 100;
    this.isImporting = false;
    this.loadDataCallback();
    const msg = resolvedCount > 0
      ? `冲突处理完成，额外导入 ${resolvedCount} 条笔记`
      : '冲突处理完成';
    this.safeShowToast(msg);
  }

  /**
   * 处理冲突用户操作
   * 根据 action（skip/overwrite/keepBoth）处理当前冲突项
   * @param action 用户选择的操作：skip、overwrite、keepBoth
   */
  private async handleConflict(action: string) {
    if (!this.currentConflict || this.isProcessingConflict) {
      return;
    }
    this.isProcessingConflict = true;
    try {
      switch (action) {
        case 'skip':
          break;
        case 'overwrite':
          const deleteOk = await this.memoService.deleteMemo(this.currentConflict.existingId);
          if (deleteOk) {
            const overwriteMemo = this.currentConflict.memo;
            const copy: ImportMemoData = {
              title: overwriteMemo.title,
              summary: overwriteMemo.summary || '',
              content: overwriteMemo.content,
              recordDate: overwriteMemo.recordDate,
              createTime: Date.now(),
              updateTime: Date.now()
            };
            this.resolvedMemos.push(copy);
          } else {
            this.safeShowToast('覆盖失败：无法删除已有笔记');
          }
          break;
        case 'keepBoth':
          const keepMemo = this.currentConflict.memo;
          const copy: ImportMemoData = {
            title: keepMemo.title + '(副本)',
            summary: keepMemo.summary || '',
            content: keepMemo.content,
            recordDate: keepMemo.recordDate,
            createTime: Date.now(),
            updateTime: Date.now()
          };
          this.resolvedMemos.push(copy);
          break;
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'handleConflict failed: %{public}s', msg);
      this.safeShowToast('操作失败');
    } finally {
      this.isProcessingConflict = false;
    }
    this.nextConflict();
  }

  // ==================== UI 分区（@Builder 抽离） ====================

  /**
   * 半透明遮罩层
   * @param zIndex 层级
   * @param onClose 点击遮罩后的回调
   */
  @Builder
  private overlayPanel(zIndex: number, onClose: () => void) {
    Column() {
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .position({ x: 0, y: 0 })
    .zIndex(zIndex)
    .onClick(() => {
      onClose();
    });
  }

  /**
   * 数据管理主菜单（底部弹层）
   * 注意：本面板常驻（HomePage 在 isManageMenuVisible 时挂载本组件），不依赖 isManageMenuVisible
   */
  @Builder
  private menuPanel() {
    this.overlayPanel(9, (): void => {
      this.isManageMenuVisible = false;
      this.onCloseCallback();
    });

    Column() {
      Text('数据管理').fontSize(18).fontWeight('Bold').fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 16 });

      Row() {
        SymbolGlyph($r('sys.symbol.share'))
          .fontSize(20)
          .margin({ left: 20, right: 5 })
        Text('导出数据').fontSize(16).fontColor(CommonConstants.TEXT_COLOR)
      }
      .width('100%')
      .padding(10)
      .backgroundColor(CommonConstants.CANCEL_BG)
      .borderRadius(20)
      .margin({ bottom: 10 })
      .onClick(() => {
        this.exportData();
      });

      Row() {
        SymbolGlyph($r('sys.symbol.folder'))
          .fontSize(20)
          .margin({ left: 20, right: 5 })
        Text('导入数据').fontSize(16).fontColor(CommonConstants.TEXT_COLOR)
      }
      .width('100%')
      .padding(10)
      .backgroundColor(CommonConstants.CANCEL_BG)
      .borderRadius(20)
      .margin({ bottom: 10 })
      .onClick(() => {
        this.importData();
      });

      Row() {
        SymbolGlyph($r('sys.symbol.gearshape'))
          .fontSize(20)
          .margin({ left: 20, right: 5 })
        Text('导入导出设置').fontSize(16).fontColor(CommonConstants.TEXT_COLOR)
      }
      .width('100%')
      .padding(10)
      .backgroundColor(CommonConstants.CANCEL_BG)
      .borderRadius(20)
      .margin({ bottom: 10 })
      .onClick(() => {
        this.showSettings();
      });

      Button() {
        Text('取消').fontSize(18).fontColor(CommonConstants.THEME_COLOR);
      }
      .width('100%')
      .padding(12)
      .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
      .borderRadius(24)
      .margin({ top: 10 })
      .onClick(() => {
        this.isManageMenuVisible = false;
        this.onCloseCallback();
      });
    }
    .width('100%')
    .padding({
      top: 16,
      left: 16,
      right: 16,
      bottom: 32
    })
    .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
    .borderRadius({ topLeft: 16, topRight: 16 })
    .position({ bottom: 0 })
    .zIndex(10);
  }

  /**
   * 导出选项弹窗（范围/年份/名言选择）
   */
  @Builder
  private exportOptionsPanel() {
    this.overlayPanel(15, (): void => {
      this.showExportOptions = false;
    });

    Column() {
      Text('导出选项').fontSize(18).fontWeight('Bold').fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 12 });

      Column() {
        Text('导出范围').fontSize(14).fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 8 });
        Row() {
          Radio({ value: 'all', group: 'exportRange' }).checked(this.exportAll)
            .onChange((checked: boolean) => {
              if (checked) {
                this.exportAll = true;
                this.selectedYear = null;
              }
            });
          Text('全部数据').fontSize(14).fontColor(CommonConstants.TEXT_COLOR).margin({ left: 8 });
        }
        .margin({ bottom: 5 });

        Row() {
          Radio({ value: 'year', group: 'exportRange' }).checked(!this.exportAll)
            .onChange((checked: boolean) => {
              if (checked) {
                this.exportAll = false;
                if (this.availableYears.length > 0 && !this.selectedYear) {
                  this.selectedYear = this.availableYears[0];
                }
              }
            });
          Text('指定年份').fontSize(14).fontColor(CommonConstants.TEXT_COLOR).margin({ left: 8 });
        }

        if (!this.exportAll) {
          if (this.availableYears.length > 0) {
            Row({ space: 8 }) {
              ForEach(this.availableYears, (year: string) => {
                Button(year)
                  .height(40)
                  .backgroundColor(this.selectedYear === year ? CommonConstants.THEME_COLOR : CommonConstants.CANCEL_BG)
                  .fontColor(this.selectedYear === year ? CommonConstants.TEXT_COLOR_WHITE : CommonConstants.TEXT_COLOR)
                  .borderRadius(20)
                  .flexGrow(1)
                  .onClick(() => {
                    this.selectedYear = year;
                  });
              });
            }
            .width('100%').justifyContent(FlexAlign.Center).margin({ bottom: 16 })
          } else {
            Text('暂无数据').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY);
          }
        }
      }
      .margin({ bottom: 16 });

      Column() {
        Text('其他选项').fontSize(14).fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 8 })
        Row() {
          Toggle({ type: ToggleType.Checkbox, isOn: this.exportQuotes })
            .onChange((isOn: boolean) => {
              this.exportQuotes = isOn;
            })
          Text('同时导出名言').fontSize(14).fontColor(CommonConstants.TEXT_COLOR).margin({ left: 8 })
        }
        .margin({ bottom: 12 })
      }
      .margin({ bottom: 16 });

      Row() {
        Button() {
          Text('取消').fontSize(14).fontColor(CommonConstants.THEME_COLOR);
        }
        .width(CommonConstants.BUTTON_PAIR_WIDTH)
        .height(40)
        .backgroundColor(CommonConstants.CANCEL_BG)
        .borderRadius(20)
        .onClick(() => {
          this.showExportOptions = false;
        });

        Button() {
          Text('确定').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_WHITE);
        }
        .width(CommonConstants.BUTTON_PAIR_WIDTH)
        .height(40)
        .backgroundColor(CommonConstants.THEME_COLOR)
        .borderRadius(20)
        .onClick(() => {
          this.isExporting = true;
          this.executeExport(this.exportAll, this.selectedYear);
        });
      }
      .width('100%').justifyContent(FlexAlign.SpaceBetween);
    }
    .width(CommonConstants.MODAL_WIDTH)
    .padding(20)
    .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
    .borderRadius(16)
    .position({ x: '7.5%', y: '30%' })
    .zIndex(16);
  }

  /**
   * 导入/导出进度弹窗（共用）
   * @param title 标题（"正在导入..." / "正在导出..."）
   * @param progress 进度值（0-100）
   */
  @Builder
  private progressPanel(title: string, progress: number) {
    Column() {
      Text(title).fontSize(16).fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 16 });
      Progress({ value: progress, total: 100, type: ProgressType.Linear })
        .width(CommonConstants.PROGRESS_MODAL_WIDTH)
        .color(CommonConstants.THEME_COLOR);
      Text(`${progress}%`).fontSize(14).fontColor(CommonConstants.TEXT_COLOR_TERTIARY).margin({ top: 8 });
    }
    .width(CommonConstants.PROGRESS_MODAL_WIDTH)
    .padding(24)
    .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
    .borderRadius(16)
    .position({ x: '10%', y: '40%' })
    .zIndex(20)
    .alignItems(HorizontalAlign.Center);
  }

  /**
   * 导入冲突处理弹窗
   */
  @Builder
  private conflictDialogPanel() {
    Column() {
      Text('检测到笔记冲突')
        .fontSize(18)
        .fontWeight('Bold')
        .fontColor(CommonConstants.TEXT_COLOR)
        .margin({ bottom: 16 });
      Text(`冲突文件: ${this.currentConflict!.memo.title}`)
        .fontSize(14)
        .fontColor(CommonConstants.TEXT_COLOR)
        .margin({ bottom: 8 });
      Text(`日期: ${DateUtils.formatToDisplay(this.currentConflict!.memo.recordDate)}`)
        .fontSize(14)
        .fontColor(CommonConstants.TEXT_COLOR_TERTIARY)
        .margin({ bottom: 16 });
      if (this.isProcessingConflict) {
        LoadingProgress().width(24).height(24).margin({ bottom: 12 });
      }
      Row() {
        Button() {
          Text('跳过').fontSize(14).fontColor(CommonConstants.THEME_COLOR);
        }
        .width(CommonConstants.BUTTON_TRIPLE_WIDTH)
        .height(40)
        .backgroundColor(CommonConstants.CANCEL_BG)
        .borderRadius(8)
        .enabled(!this.isProcessingConflict)
        .onClick(() => {
          this.handleConflict('skip');
        });

        Button() {
          Text('覆盖').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_WHITE);
        }
        .width(CommonConstants.BUTTON_TRIPLE_WIDTH)
        .height(40)
        .backgroundColor(CommonConstants.DANGER_COLOR)
        .borderRadius(8)
        .enabled(!this.isProcessingConflict)
        .onClick(() => {
          this.handleConflict('overwrite');
        });

        Button() {
          Text('保留两者').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_WHITE);
        }
        .width(CommonConstants.BUTTON_TRIPLE_WIDTH)
        .height(40)
        .backgroundColor(CommonConstants.THEME_COLOR)
        .borderRadius(8)
        .enabled(!this.isProcessingConflict)
        .onClick(() => {
          this.handleConflict('keepBoth');
        });
      }
      .width('100%').justifyContent(FlexAlign.SpaceBetween);
    }
    .width(CommonConstants.MODAL_WIDTH)
    .padding(24)
    .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
    .borderRadius(16)
    .position({ x: '7.5%', y: '30%' })
    .zIndex(25);
  }

  /**
   * 导入导出设置弹窗（自动备份）
   */
  @Builder
  private settingsPanel() {
    this.overlayPanel(15, (): void => {
      this.isSettingsVisible = false;
    });

    Column() {
      Text('导入导出设置').fontSize(18).fontWeight('Bold').fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 12 });
      Row() {
        Text('启用自动备份').fontSize(14).fontColor(CommonConstants.TEXT_COLOR);
        Toggle({ type: ToggleType.Switch, isOn: this.autoBackupEnabled })
          .onChange((isOn: boolean) => {
            this.autoBackupEnabled = isOn;
          });
      }
      .width('100%').justifyContent(FlexAlign.SpaceBetween).margin({ bottom: 12 });

      if (this.autoBackupEnabled) {
        Text('备份频率').fontSize(14).fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 8 });
        Row() {
          ForEach(['daily', 'weekly', 'monthly'], (frequency: string) => {
            Button(frequency === 'daily' ? '每天' : frequency === 'weekly' ? '每周' : '每月')
              .width(CommonConstants.BUTTON_TRIPLE_WIDTH)
              .height(40)
              .backgroundColor(
                this.autoBackupFrequency === frequency ? CommonConstants.THEME_COLOR : CommonConstants.CANCEL_BG)
              .fontColor(
                this.autoBackupFrequency === frequency ? CommonConstants.TEXT_COLOR_WHITE : CommonConstants.TEXT_COLOR)
              .borderRadius(20)
              .onClick(() => {
                this.autoBackupFrequency = frequency;
              });
          });
        }
        .width('100%').justifyContent(FlexAlign.SpaceBetween).margin({ bottom: 12 });
      }
      Button() {
        Text('保存设置').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_WHITE);
      }
      .width('100%')
      .height(40)
      .backgroundColor(CommonConstants.THEME_COLOR)
      .borderRadius(20)
      .margin({ top: 10 })
      .onClick(() => {
        this.saveSettings();
      });
    }
    .width(CommonConstants.MODAL_WIDTH)
    .padding(20)
    .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
    .borderRadius(16)
    .position({ x: '7.5%', y: '30%' })
    .zIndex(16);
  }

  /**
   * 组件构建
   * 渲染全屏数据管理弹层：主菜单、导出选项、进度弹窗、冲突处理、设置面板
   */
  build() {
    Stack() {
      // 主菜单常驻（HomePage 在 isManageMenuVisible 时挂载本组件）
      this.menuPanel();

      if (this.showExportOptions) {
        this.exportOptionsPanel();
      }

      if (this.isImporting) {
        this.progressPanel('正在导入...', this.importProgress);
      }

      if (this.isExporting) {
        this.progressPanel('正在导出...', this.exportProgress);
      }

      if (this.showConflictDialog && this.currentConflict) {
        this.conflictDialogPanel();
      }

      if (this.isSettingsVisible) {
        this.settingsPanel();
      }
    }
    .width('100%').height('100%')
  }
}
