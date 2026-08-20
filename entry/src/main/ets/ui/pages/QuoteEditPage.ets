/**
 * QuoteEditPage — 名言编辑页面
 * 职责：新建或编辑名言，支持名言正文和作者输入
 *
 * 使用方：QuoteManagePage 新建/编辑按钮
 * 初始化：由路由参数 mode/quoteId 判断模式，自行初始化 QuoteService
 */

import CommonConstants from '../../constants/CommonConstants';
import { safeAreaTopValue } from '../../entryability/EntryAbility';
import { QuoteService } from '../../services/QuoteService';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { promptAction } from '@kit.ArkUI';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { appStateManager, OperationType } from '../../utils/AppStateManager';
import { QuoteEditRouteParams } from '../../constants/RouterParams';

const DOMAIN = 0x0000;
const TAG = 'QuoteEditPage';

/**
 * 安全显示 Toast 提示
 * @param message 提示内容
 */
function safeShowToast(message: string): void {
  try {
    promptAction.showToast({ message, duration: 2000 });
  } catch (e) {
    hilog.error(DOMAIN, TAG, 'safeShowToast failed');
  }
}

/**
 * 名言编辑页面
 * 职责：新建或编辑名言，支持名言正文和作者输入
 */
@Entry
@Component
export struct QuoteEditPage {
  /** 名言内容 */
  @State content: string = '';
  /** 作者或出处 */
  @State author: string = '';
  /** 是否为编辑模式（true=编辑，false=新建） */
  @State isEditMode: boolean = false;
  /** 是否正在加载数据（编辑模式下加载名言详情） */
  @State isLoading: boolean = false;
  /** 是否正在保存中 */
  @State isSaving: boolean = false;
  /** 离开确认弹窗是否显示 */
  @State showLeaveConfirm: boolean = false;
  /** 名言服务单例 */
  private quoteService: QuoteService = QuoteService.getInstance();
  /** 编辑模式下的名言 ID */
  private editQuoteId: number = 0;

  /**
   * 页面出现时触发
   * 根据路由参数判断是新建模式还是编辑模式
   */
  aboutToAppear() {
    const params = this.getUIContext().getRouter().getParams() as QuoteEditRouteParams;
    if (params) {
      const mode = params.mode;
      if (mode === 'edit') {
        this.isEditMode = true;
        this.editQuoteId = params.quoteId || 0;
        this.loadQuote();
      }
    }
  }

  /**
   * 加载名言数据
   * 编辑模式下根据 quoteId 从 QuoteService 获取名言详情
   */
  private async loadQuote() {
    this.isLoading = true;
    try {
      const quote = await this.quoteService.getQuoteById(this.editQuoteId);
      if (quote) {
        this.content = quote.content;
        this.author = quote.author;
      }
    } catch (e) {
      safeShowToast('加载名言失败');
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 检查是否有内容输入
   * @returns 是否有内容或作者输入
   */
  private hasContent(): boolean {
    return this.content.trim() !== '' || this.author.trim() !== '';
  }

  /**
   * 处理返回/离开
   * 如果有未保存内容，显示确认弹窗
   */
  private handleBack() {
    if (this.hasContent()) {
      this.showLeaveConfirm = true;
    } else {
      this.getUIContext().getRouter().back();
    }
  }

  /**
   * 确认离开
   * 关闭确认弹窗并返回上一页
   */
  private confirmLeave() {
    this.showLeaveConfirm = false;
    this.getUIContext().getRouter().back();
  }

  /**
   * 取消离开
   * 关闭确认弹窗，留在当前页
   */
  private cancelLeave() {
    this.showLeaveConfirm = false;
  }

  /**
   * 保存名言
   * 编辑模式下更新名言，新建模式下插入名言
   * 保存成功后记录操作并返回上一页
   */
  private async handleSave() {
    if (this.content.trim().length === 0) {
      safeShowToast('请输入名言内容');
      return;
    }
    this.isSaving = true;
    try {
      if (this.isEditMode) {
        const ok = await this.quoteService.updateQuote(this.editQuoteId, this.content.trim(), this.author.trim());
        if (ok) {
          safeShowToast('更新成功');
          appStateManager.recordOperation(OperationType.UPDATE, this.editQuoteId);
          this.getUIContext().getRouter().back();
        } else {
          safeShowToast('更新失败');
        }
      } else {
        const id = await this.quoteService.insertQuote(this.content.trim(), this.author.trim());
        if (id > 0) {
          safeShowToast('添加成功');
          appStateManager.recordOperation(OperationType.CREATE, id);
          this.getUIContext().getRouter().back();
        } else {
          safeShowToast('添加失败');
        }
      }
    } catch (e) {
      safeShowToast('保存失败');
    } finally {
      this.isSaving = false;
    }
  }

  /**
   * 页面构建
   * 渲染页面 UI，根据状态展示：加载中 / 编辑表单
   * 包含：顶部导航栏、名言内容输入、作者输入、保存按钮
   */
  build() {
    Column() {
      Row() {
        Button() {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize(20)
            .fontColor([CommonConstants.TEXT_COLOR_WHITE])
            .fontWeight(FontWeight.Bold)
        }
        .width(36)
        .height(36)
        .backgroundColor('rgba(255, 255, 255, 0.2)')
        .borderRadius(18)
        .onClick(() => {
          this.handleBack();
        })

        Text(this.isEditMode ? '编辑名言' : '新建名言')
          .fontSize(22)
          .fontWeight('Bold')
          .fontColor(CommonConstants.TEXT_COLOR_WHITE)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)

        Button() {
          if (this.isSaving) {
            LoadingProgress().width(16).height(16)
          } else {
            Text('保存')
              .fontSize(14)
              .fontColor(CommonConstants.TEXT_COLOR_WHITE)
          }
        }
        .width(64)
        .height(32)
        .backgroundColor('rgba(255, 255, 255, 0.2)')
        .borderRadius(16)
        .onClick(() => {
          this.handleSave();
        })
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

      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40)
          Text('加载中...').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 8 })
        }
        .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column({ space: 20 }) {
            Column() {
              Text('名言内容')
                .fontSize(16)
                .fontWeight('Medium')
                .fontColor(CommonConstants.TEXT_COLOR)
                .width(CommonConstants.CARD_WIDTH)
                .margin({ bottom: 8 })
                .textAlign(TextAlign.Center)

              TextArea({ text: this.content, placeholder: '请输入名言内容...' })
                .fontSize(16)
                .fontColor(CommonConstants.TEXT_COLOR)
                .backgroundColor(CommonConstants.INPUT_BG)
                .borderRadius(12)
                .padding(15)
                .width(CommonConstants.FORM_INPUT_WIDTH)
                .constraintSize({ minHeight: 50 })
                .onChange((value: string) => {
                  this.content = value;
                })
            }

            Column() {
              Text('作者')
                .fontSize(16)
                .fontWeight('Medium')
                .fontColor(CommonConstants.TEXT_COLOR)
                .width(CommonConstants.CARD_WIDTH)
                .margin({ bottom: 8 })
                .textAlign(TextAlign.Center)

              TextInput({ text: this.author, placeholder: '请输入作者或出处...' })
                .fontSize(16)
                .fontColor(CommonConstants.TEXT_COLOR)
                .backgroundColor(CommonConstants.INPUT_BG)
                .borderRadius(12)
                .padding(15)
                .width(CommonConstants.FORM_INPUT_WIDTH)
                .height(50)
                .onChange((value: string) => {
                  this.author = value;
                })
            }
          }
          .width('100%')
          .padding(16)
        }
        .width('100%')
        .flexGrow(1)
        .scrollBar(BarState.Auto)
      }

      if (this.showLeaveConfirm) {
        ConfirmDialog({
          visible: this.showLeaveConfirm,
          title: '是否离开？',
          message: '离开后将不会保存相关内容',
          confirmText: '确认离开',
          onCancel: () => {
            this.cancelLeave();
          },
          onConfirm: () => {
            this.confirmLeave();
          }
        })
      }
    }
    .padding({ top: safeAreaTopValue })
    .width('100%').height('100%').backgroundColor(CommonConstants.BACKGROUND_COLOR)
  }
}
