/**
 * MonthDetailPage — 月份详情页面
 * 职责：展示指定年份-月份的所有笔记列表，支持视图切换、排序、删除和创建
 *
 * 使用方：CategoryPage 月份列表项点击进入
 * 初始化：由路由参数 year/month 加载数据，自行初始化 CategoryService/MemoService
 */

import CommonConstants from '../../constants/CommonConstants';
import { safeAreaTopValue } from '../../entryability/EntryAbility';
import { RouterUtils } from '../../utils/RouterUtils';
import { promptAction } from '@kit.ArkUI';
import { DetailRouteParams, EditRouteParams, MonthDetailRouteParams } from '../../constants/RouterParams';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { appStateManager, AppStateKeys, EventData } from '../../utils/AppStateManager';
import { CategoryService } from '../../services/CategoryService';
import { MemoService } from '../../services/MemoService';
import { DateUtils } from '../../utils/DateUtils';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { NoteListComponent } from '../components/NoteListComponent';
import { NoteItem } from '../../data/model/DataModel';

const DOMAIN = 0x0000;
const TAG = 'MonthDetailPage';

function safeShowToast(message: string): void {
  try {
    promptAction.showToast({ message, duration: 2000 });
  } catch (e) {
    hilog.error(DOMAIN, TAG, 'safeShowToast failed: %{public}s', String(e));
  }
}

@Entry
@Component
export struct MonthDetailPage {

  /** 是否大卡片模式（true=大卡片，false=小卡片） */
  @State isBigCardMode: boolean = false;
  /** 是否正序排列（true=正序，false=倒序） */
  @State isAscending: boolean = true;
  /** 当前年份 */
  @State year: number = 2026;
  /** 当前月份 */
  @State month: number = 1;
  /** 是否首次加载（用于显示全屏加载状态） */
  @State isInitialLoading: boolean = true;
  /** 是否正在加载数据 */
  @State isLoading: boolean = true;
  /** 笔记列表（原始数据） */
  @State notes: NoteItem[] = [];
  /** 笔记列表（排序后用于展示） */
  @State displayNotes: NoteItem[] = [];
  /** 滚动位置（用于保持滚动状态） */
  @State scrollPosition: number = 0;
  /** 删除确认弹窗是否显示 */
  @State showDeleteConfirm: boolean = false;
  /** 待删除笔记 ID */
  @State deleteTargetId: number = 0;
  /** 待删除笔记标题 */
  @State deleteTargetTitle: string = '';
  /** 根容器宽度（用于面积变化监听） */
  @State rootWidth: number = 0;
  /** 根容器高度 */
  @State rootHeight: number = 0;
  /** 内容区宽度 */
  @State contentWidth: number = 0;
  /** 内容区高度 */
  @State contentHeight: number = 0;
  /** 空状态区宽度 */
  @State emptyWidth: number = 0;
  /** 空状态区高度 */
  @State emptyHeight: number = 0;
  /** 分类服务单例 */
  private categoryService: CategoryService = CategoryService.getInstance();
  /** 笔记服务单例 */
  private memoService: MemoService = MemoService.getInstance();
  /** 应用上下文 */
  private context: common.Context | null = null;
  /** 数据变更事件回调（用于笔记增删改后自动刷新） */
  private dataChangedCallback = (eventData?: EventData) => {
    hilog.info(DOMAIN, TAG, 'dataChangedCallback: 触发数据变更回调');
    if (eventData) {
      this.loadData();
    }
  };

  /**
   * 页面出现时触发
   * 初始化 Context，解析路由参数，加载月份笔记数据，订阅数据变更事件
   */
  aboutToAppear() {
    this.context = getContext(this) as common.Context;
    if (!this.context) {
      hilog.info(DOMAIN, TAG, 'aboutToAppear: context为null');
      return;
    }

    const params = this.getUIContext().getRouter().getParams() as MonthDetailRouteParams;
    if (params) {
      this.year = params.year || 2026;
      this.month = params.month || 1;
      this.isAscending = params.isAscending ?? true;
      this.isBigCardMode = params.isBigCardMode ?? false;
    }
    hilog.info(DOMAIN, TAG,
      'aboutToAppear: year=%{public}d, month=%{public}d, isAscending=%{public}s, isBigCardMode=%{public}s, safeAreaTopValue=%{public}d',
      this.year, this.month, String(this.isAscending), String(this.isBigCardMode), safeAreaTopValue);
    this.loadData();
    appStateManager.on('dataChanged', this.dataChangedCallback);
  }

  /**
   * 页面消失时触发
   * 取消订阅数据变更事件，清空笔记列表
   */
  aboutToDisappear() {
    hilog.info(DOMAIN, TAG, 'aboutToDisappear: 页面即将销毁');
    appStateManager.off('dataChanged', this.dataChangedCallback);
    this.notes = [];
  }

  /**
   * 页面显示时触发
   * 检查是否需要刷新（由 AppStore 的刷新标志控制）
   */
  onPageShow() {
    const refreshNeeded = appStateManager.getRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED);
    hilog.info(DOMAIN, TAG, 'onPageShow: refreshNeeded=%{public}s', String(refreshNeeded));
    if (refreshNeeded) {
      hilog.info(DOMAIN, TAG, 'onPageShow: 条件满足，开始刷新');
      this.loadData();
      appStateManager.clearRefreshNeeded(AppStateKeys.CATEGORY_REFRESH_NEEDED);
    } else {
      hilog.info(DOMAIN, TAG, 'onPageShow: 条件不满足，跳过刷新');
    }
  }

  /**
   * 加载月份笔记数据
   * 从 CategoryService 和 MemoService 获取指定年份-月份的笔记列表
   * 加载完成后自动排序并记录渲染分支日志
   */
  async loadData() {
    const isInitialLoad = this.isInitialLoading;
    this.isLoading = true;
    hilog.info(DOMAIN, TAG, 'loadData: 开始加载数据, isInitialLoad=%{public}s, notes.length=%{public}d',
      String(isInitialLoad), this.notes.length);
    try {
      await this.categoryService.init(this.context);
      await this.memoService.init(this.context);

      const memos = await this.categoryService.getMemosByYearMonth(this.year, this.month, this.isAscending);

      this.notes = memos.map((memo): NoteItem => ({
        id: memo.id,
        title: memo.title,
        content: memo.content,
        date: DateUtils.formatToDisplay(memo.recordDate),
        color: memo.cardColor,
        summary: memo.summary
      }));
      this.sortAndDisplay();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'loadData failed');
      this.notes = [];
      this.displayNotes = [];
    } finally {
      this.isLoading = false;
      if (isInitialLoad) {
        this.isInitialLoading = false;
      }
      this.logBuildBranch();
      hilog.info(DOMAIN, TAG,
        'loadData: 结束加载, notes.length=%{public}d, displayNotes.length=%{public}d, isInitialLoading=%{public}s',
        this.notes.length, this.displayNotes.length, String(this.isInitialLoading));
    }
  }

  /**
   * 记录构建分支日志
   * 输出当前页面渲染分支：INITIAL_LOADING / EMPTY / HAS_DATA
   */
  private logBuildBranch(): void {
    hilog.info(DOMAIN, TAG,
      'build: isInitialLoading=%{public}s, notes.length=%{public}d, displayNotes.length=%{public}d',
      String(this.isInitialLoading), this.notes.length, this.displayNotes.length);
    if (this.isInitialLoading) {
      hilog.info(DOMAIN, TAG, 'build branch: INITIAL_LOADING');
    } else if (this.notes.length === 0) {
      hilog.info(DOMAIN, TAG, 'logBuildBranch: EMPTY, notes.length=0');
    } else {
      hilog.info(DOMAIN, TAG, 'build branch: HAS_DATA, displayNotes.length=%{public}d', this.displayNotes.length);
    }
  }

  /**
   * 切换视图模式
   * 在大卡片/小卡片视图之间切换
   */
  toggleView() {
    hilog.info(DOMAIN, TAG, 'toggleView: isBigCardMode=%{public}s -> %{public}s',
      String(this.isBigCardMode), String(!this.isBigCardMode));
    this.isBigCardMode = !this.isBigCardMode;
  }

  /**
   * 切换排序方式
   * 在正序/倒序之间切换，并重新加载数据
   */
  toggleSort() {
    hilog.info(DOMAIN, TAG, 'toggleSort: isAscending=%{public}s -> %{public}s',
      String(this.isAscending), String(!this.isAscending));
    this.isAscending = !this.isAscending;
    this.loadData();
  }

  /**
   * 排序并展示
   * 根据 isAscending 对 notes 按日期排序，结果写入 displayNotes
   */
  private sortAndDisplay() {
    const sorted = [...this.notes];
    sorted.sort((a, b) => {
      if (this.isAscending) {
        return new Date(a.date).getTime() - new Date(b.date).getTime();
      } else {
        return new Date(b.date).getTime() - new Date(a.date).getTime();
      }
    });
    this.displayNotes = sorted;
  }

  /**
   * 刷新数据
   * 重新加载月份笔记数据，由 NoteListComponent 的下拉刷新触发
   */
  async refreshData() {
    hilog.info(DOMAIN, TAG, 'refreshData: 开始刷新数据');
    await this.loadData();
    hilog.info(DOMAIN, TAG, 'refreshData: 刷新完成（isRefreshing 由 NoteListComponent 管理）');
  }

  /**
   * 编辑笔记
   * 跳转到编辑页面
   * @param note 要编辑的笔记
   */
  private handleEdit(note: NoteItem) {
    hilog.info(DOMAIN, TAG, 'handleEdit: 打开详情页, note.id=%{public}d, title=%{public}s',
      note.id, note.title.substring(0, 20));
    const params: EditRouteParams = { id: note.id };
    RouterUtils.navigateTo('ui/pages/EditPage', params);
  }

  /**
   * 点击笔记
   * 更新最后访问时间并跳转到详情页
   * @param note 被点击的笔记
   */
  private async handleNoteClick(note: NoteItem) {
    await this.memoService.updateLastViewTime(note.id);
    const params: DetailRouteParams = { id: note.id, year: this.year, month: this.month };
    RouterUtils.navigateTo<DetailRouteParams>('ui/pages/DetailPage', params);
  }

  /**
   * 开始删除笔记
   * 显示删除确认弹窗
   * @param note 要删除的笔记
   */
  private handleDeleteStart(note: NoteItem) {
    hilog.info(DOMAIN, TAG, 'handleDeleteStart: 准备删除, note.id=%{public}d, title=%{public}s',
      note.id, note.title.substring(0, 20));
    this.deleteTargetId = note.id;
    this.deleteTargetTitle = note.title;
    this.showDeleteConfirm = true;
  }

  /**
   * 确认删除
   * 调用 MemoService 删除，成功后刷新列表
   */
  private async confirmDelete() {
    hilog.info(DOMAIN, TAG, 'confirmDelete: 确认删除, deleteTargetId=%{public}d, deleteTargetTitle=%{public}s',
      this.deleteTargetId, this.deleteTargetTitle.substring(0, 20));
    this.showDeleteConfirm = false;
    try {
      const ok = await this.memoService.deleteMemo(this.deleteTargetId);
      if (ok) {
        hilog.info(DOMAIN, TAG, 'confirmDelete: 删除成功');
        safeShowToast('删除成功');
        this.loadData();
      } else {
        hilog.info(DOMAIN, TAG, 'confirmDelete: 删除失败');
        safeShowToast('删除失败');
      }
    } catch (e) {
      hilog.info(DOMAIN, TAG, 'confirmDelete: 删除异常=%{public}s', String(e));
      safeShowToast('删除失败');
    }
  }

  /**
   * 取消删除
   * 关闭删除确认弹窗
   */
  private cancelDelete() {
    hilog.info(DOMAIN, TAG, 'cancelDelete: 取消删除');
    this.showDeleteConfirm = false;
  }

  /**
   * 创建第一条笔记
   * 空状态下点击创建按钮，跳转到编辑页并预填当前年月
   */
  private createFirstNote() {
    hilog.info(DOMAIN, TAG, 'createFirstNote: 点击创建第一条记录');
    const dt = new Date(this.year, this.month - 1, 1).getTime();
    const params: EditRouteParams = { date: dt };
    RouterUtils.navigateTo('ui/pages/EditPage', params);
  }

  /**
   * 页面构建
   * 渲染页面 UI，根据状态展示：加载中 / 空状态 / 笔记列表
   * 包含：顶部导航栏、视图切换、排序、删除确认弹窗
   */
  build() {
    Stack() {
      Column() {
        Row() {
          Row() {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(22)
              .fontColor([CommonConstants.TEXT_COLOR_WHITE])
              .fontWeight(FontWeight.Bold)
          }
          .width(36)
          .height(36)
          .backgroundColor('rgba(255, 255, 255, 0.2)')
          .borderRadius(18)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          });

          Text(`${this.year}年${this.month}月`)
            .fontSize(22)
            .fontWeight('Bold')
            .fontColor(CommonConstants.TEXT_COLOR_WHITE)
            .textAlign(TextAlign.Center)
            .layoutWeight(1);

          Row({ space: 12 }) {
            Row() {
              SymbolGlyph(this.isBigCardMode ? $r('sys.symbol.list_bullet') : $r('sys.symbol.square_grid_2x2'))
                .fontSize(18)
                .fontColor([CommonConstants.TEXT_COLOR_WHITE])
                .fontWeight(FontWeight.Bold)
            }
            .width(36)
            .height(36)
            .backgroundColor('rgba(255, 255, 255, 0.2)')
            .borderRadius(18)
            .justifyContent(FlexAlign.Center)
            .onClick(() => {
              this.toggleView();
            })

            Row() {
              SymbolGlyph(this.isAscending ? $r('sys.symbol.arrow_up') : $r('sys.symbol.arrow_down'))
                .fontSize(18)
                .fontColor([CommonConstants.TEXT_COLOR_WHITE])
                .fontWeight(FontWeight.Bold)
            }
            .width(36)
            .height(36)
            .backgroundColor('rgba(255, 255, 255, 0.2)')
            .borderRadius(18)
            .justifyContent(FlexAlign.Center)
            .onClick(() => {
              this.toggleSort();
            })
          }
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({
          left: 16,
          right: 16,
          top: 5,
          bottom: 5
        })
        .backgroundColor(CommonConstants.THEME_COLOR)
        .alignItems(VerticalAlign.Center)

        Column() {
          if (this.isInitialLoading) {
            Column() {
              LoadingProgress().width(40).height(40)
              Text('加载中...').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 8 })
            }
            .width('100%')
            .flexGrow(1)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          } else if (this.notes.length === 0) {
            Column() {
              SymbolGlyph($r('sys.symbol.doc')).fontSize(80).margin({ bottom: 16 });
              Text('暂无数据')
                .fontSize(16)
                .fontWeight('Medium')
                .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                .margin({ bottom: 8 });
              Text('该月份还没有记录')
                .fontSize(14)
                .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                .margin({ bottom: 24 });
              Button('创建第一条记录')
                .width(200)
                .height(40)
                .fontSize(14)
                .backgroundColor(CommonConstants.THEME_COLOR)
                .onClick(() => {
                  this.createFirstNote();
                });
            }
            .width('100%')
            .flexGrow(1)
            .padding({ top: 20 })
            .alignItems(HorizontalAlign.Center)
            .justifyContent(FlexAlign.Center)
            .onAreaChange((_oldValue: Area, newValue: Area) => {
              this.emptyWidth = newValue.width as number;
              this.emptyHeight = newValue.height as number;
              hilog.info(DOMAIN, TAG, 'empty area: width=%{public}s, height=%{public}s',
                String(this.emptyWidth), String(this.emptyHeight));
            })
          } else {
            NoteListComponent({
              displayNotes: this.displayNotes,
              isBigCardMode: this.isBigCardMode,
              year: this.year,
              month: this.month,
              onRefresh: async (): Promise<void> => {
                await this.refreshData();
              },
              onEditNote: (note: NoteItem): void => {
                this.handleEdit(note);
              },
              onDeleteNote: (note: NoteItem): void => {
                this.handleDeleteStart(note);
              },
              onNoteClick: async (note: NoteItem): Promise<void> => {
                await this.handleNoteClick(note);
              }
            })
          }
        }
        .margin({ bottom: 30 })
        .width('100%')
        .height('100%')
        .padding({ top: 5 })
        .onAreaChange((_oldValue: Area, newValue: Area) => {
          this.contentWidth = newValue.width as number;
          this.contentHeight = newValue.height as number;
          hilog.info(DOMAIN, TAG, 'content area: width=%{public}s, height=%{public}s',
            String(this.contentWidth), String(this.contentHeight));
        })
      }

      if (this.showDeleteConfirm) {
        ConfirmDialog({
          visible: this.showDeleteConfirm,
          title: '确认删除',
          message: `确定要删除"${this.deleteTargetTitle}"吗？\n删除后将无法恢复！`,
          confirmText: '删除',
          onCancel: () => {
            this.cancelDelete();
          },
          onConfirm: () => {
            this.confirmDelete();
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: safeAreaTopValue })
    .backgroundColor(CommonConstants.BACKGROUND_COLOR)
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      this.rootWidth = newValue.width as number;
      this.rootHeight = newValue.height as number;
      hilog.info(DOMAIN, TAG, 'root area: width=%{public}s, height=%{public}s',
        String(this.rootWidth), String(this.rootHeight));
    })
  }
}

