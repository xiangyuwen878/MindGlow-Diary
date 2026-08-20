/**
 * EditPage — 编辑/新建笔记页面
 * 职责：创建新笔记或编辑现有笔记，支持标题、日期、简介、正文、颜色选择
 *
 * 使用方：HomePage 新建按钮、笔记列表/详情页编辑入口
 * 初始化：由路由参数 id 判断模式，自行初始化 MemoService
 */

import CommonConstants from '../../constants/CommonConstants';
import { safeAreaTopValue, safeAreaBottomValue } from '../../entryability/EntryAbility';
import { PopupColorPickerComponent } from '../components/PopupColorPickerComponent';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { RouterUtils } from '../../utils/RouterUtils';
import { router } from '@kit.ArkUI';
import { EditRouteParams } from '../../constants/RouterParams';
import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { MemoService } from '../../services/MemoService';
import { DateUtils } from '../../utils/DateUtils';
import { ColorUtils } from '../../utils/ColorUtils';

const DOMAIN = 0x0000;
const TAG = 'EditPage';

/**
 * 编辑/新建笔记页面
 * 职责：创建新笔记或编辑现有笔记，支持标题、日期、简介、正文、颜色选择
 */
@Entry
@Component
export struct EditPage {
  /** 笔记 ID（编辑模式下非 0） */
  @State noteId: number = 0;
  /** 是否为编辑模式（true=编辑，false=新建） */
  @State isEditMode: boolean = false;
  /** 笔记标题 */
  @State title: string = '';
  /** 笔记正文 */
  @State content: string = '';
  /** 笔记简介 */
  @State summary: string = '';
  /** 笔记日期（显示文本） */
  @State date: string = '';
  /** 选中的卡片颜色 */
  @State selectedColor: string = '';
  /** 标题校验错误信息 */
  @State titleError: string = '';
  /** 日期校验错误信息 */
  @State dateError: string = '';
  /** 简介校验错误信息 */
  @State summaryError: string = '';
  /** 正文校验错误信息 */
  @State contentError: string = '';
  /** 颜色选择器是否显示 */
  @State isColorPickerVisible: boolean = false;
  /** 离开确认弹窗是否显示 */
  @State showLeaveConfirm: boolean = false;
  /** 笔记服务单例 */
  private memoService: MemoService = MemoService.getInstance();
  /** 应用上下文 */
  private context: common.Context | null = null;

  /**
   * 页面出现时触发（生命周期钩子）
   * 根据路由参数判断是新建模式还是编辑模式，并初始化表单
   */
  async aboutToAppear() {
    this.context = getContext(this) as common.Context;
    if (!this.context) {
      return;
    }

    const params = router.getParams() as EditRouteParams;
    if (params && params.id) {
      this.noteId = params.id;
      this.isEditMode = true;
      this.loadNoteData(params.id);
    } else {
      this.isEditMode = false;
      this.initCreateMode(params);
    }
  }

  /**
   * 加载笔记数据
   * 编辑模式下根据 id 从 MemoService 获取笔记详情并填充表单
   * @param id 笔记 ID
   */
  private async loadNoteData(id: number) {
    try {
      const memo = await this.memoService.getMemoById(id);
      if (memo) {
        this.title = memo.title;
        this.summary = memo.summary;
        this.content = memo.content;
        this.date = DateUtils.formatToDisplay(memo.recordDate);
        this.selectedColor = memo.cardColor;
      } else {
        this.showToast('未找到笔记数据');
        RouterUtils.navigateBack();
      }
    } catch (error) {
      this.showToast('加载数据失败');
      RouterUtils.navigateBack();
    }
  }

  /**
   * 初始化新建模式
   * 清空表单，设置默认日期和随机颜色
   * @param params 路由参数（可选日期）
   */
  private initCreateMode(params?: EditRouteParams) {
    this.title = '';
    this.summary = '';
    this.content = '';
    if (params && params.date) {
      this.date = DateUtils.formatToDisplay(params.date);
    } else {
      this.date = DateUtils.formatToDisplay(Date.now());
    }
    this.selectedColor = ColorUtils.getRandomColor();
  }

  /**
   * 校验表单
   * 检查标题、日期、简介、正文的格式和长度
   * @returns true 表示校验通过
   */
  private validateForm(): boolean {
    let isValid = true;

    if (!this.title.trim()) {
      this.titleError = '标题不能为空';
      isValid = false;
    } else if (this.title.length > 100) {
      this.titleError = '标题不能超过100字';
      isValid = false;
    } else {
      this.titleError = '';
    }

    if (!this.date.trim()) {
      this.dateError = '日期不能为空';
      isValid = false;
    } else if (!DateUtils.isValidDate(this.date)) {
      this.dateError = '日期格式不正确或日期不存在，请检查输入';
      isValid = false;
    } else {
      this.dateError = '';
    }

    if (!this.summary.trim()) {
      this.summaryError = '简介不能为空';
      isValid = false;
    } else if (this.summary.length > 200) {
      this.summaryError = '简介不能超过200字';
      isValid = false;
    } else {
      this.summaryError = '';
    }

    if (!this.content.trim()) {
      this.contentError = '正文不能为空';
      isValid = false;
    } else if (this.content.length > 10000) {
      this.contentError = '正文不能超过10000字';
      isValid = false;
    } else {
      this.contentError = '';
    }

    return isValid;
  }

  /**
   * 显示 Toast 提示
   * @param message 提示内容
   */
  private showToast(message: string) {
    try {
      promptAction.showToast({ message, duration: 2000 });
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'showToast failed');
    }
  }

  /**
   * 检查表单是否有内容
   * 用于判断是否需要离开确认
   * @returns true 表示有未保存内容
   */
  private hasContent(): boolean {
    return this.title.trim() !== '' || this.summary.trim() !== '' || this.content.trim() !== '';
  }

  /**
   * 处理返回
   * 如果有未保存内容，显示确认弹窗；否则直接返回
   */
  private handleBack() {
    if (this.hasContent()) {
      this.showLeaveConfirm = true;
    } else {
      RouterUtils.navigateBack();
    }
  }

  /**
   * 确认离开
   * 关闭确认弹窗并返回上一页
   */
  private confirmLeave() {
    this.showLeaveConfirm = false;
    RouterUtils.navigateBack();
  }

  /**
   * 取消离开
   * 关闭确认弹窗，留在当前页
   */
  private cancelLeave() {
    this.showLeaveConfirm = false;
  }

  /**
   * 保存笔记
   * 根据模式调用 MemoService 的 insertMemo 或 updateMemo
   * 保存成功后记录操作并返回上一页
   */
  private async saveNote() {
    hilog.info(DOMAIN, TAG, 'saveNote: isEditMode=%{public}s, title=%{public}s', String(this.isEditMode),
      this.title.substring(0, 20));
    if (!this.validateForm()) {
      this.showToast('请检查输入内容');
      return;
    }

    try {
      await this.memoService.init(this.context);
    } catch (initError) {
      this.showToast('数据库初始化失败，请重试');
      return;
    }

    const recordDate = DateUtils.parseToTimestamp(this.date);
    if (recordDate <= 0) {
      this.showToast('日期格式错误');
      return;
    }

    try {
      if (this.isEditMode) {
        const ok = await this.memoService.updateMemo(
          this.noteId, this.title.trim(), this.summary.trim(), this.content.trim(), recordDate, this.selectedColor
        );
        hilog.info(DOMAIN, TAG, 'updateMemo: ok=%{public}s', String(ok));
        if (!ok) {
          this.showToast('保存失败');
          return;
        }
        this.showToast('保存成功');
      } else {
        const newId = await this.memoService.insertMemo(
          this.title.trim(), this.summary.trim(), this.content.trim(), recordDate, this.selectedColor
        );
        hilog.info(DOMAIN, TAG, 'insertMemo: newId=%{public}d', newId);
        if (newId <= 0) {
          this.showToast('创建失败');
          return;
        }
        this.showToast('创建成功');
      }
      hilog.info(DOMAIN, TAG, 'navigateBack: 准备返回');
      RouterUtils.navigateBack();
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'saveNote异常: %{public}s', String(error));
      this.showToast(this.isEditMode ? '保存失败' : '创建失败');
    }
  }

  /**
   * 页面构建方法
   * 构建编辑/新建笔记页 UI：标题栏、表单区、颜色选择、操作按钮
   */
  build() {
    Column() {
      Row() {
        Button() {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize(22)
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

        Text(this.isEditMode ? '编辑笔记' : '新建笔记')
          .fontSize(22)
          .fontWeight('Bold')
          .fontColor(CommonConstants.TEXT_COLOR_WHITE)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)

        Row() {
          Circle()
            .width(24)
            .height(24)
            .fill(this.selectedColor)
            .margin({ right: 16 })
            .onClick(() => {
              this.isColorPickerVisible = true;
            });

          Text('保存')
            .fontSize(16).fontColor(CommonConstants.TEXT_COLOR_WHITE)
            .onClick(() => {
              this.saveNote();
            });
        }
        .alignItems(VerticalAlign.Center);
      }
      .width('100%')
      .padding({
        left: 16,
        right: 16,
        top: 5,
        bottom: 5
      })
      .backgroundColor(CommonConstants.THEME_COLOR)

      Scroll() {
        Column({ space: 15 }) {
          Column() {
            // 1. 标题（与日期区完全一致）
            Text('标题 *')
              .fontSize(16)
              .fontWeight('Medium')
              .fontColor(CommonConstants.TEXT_COLOR)
              .width(CommonConstants.CARD_WIDTH)
              .margin({ bottom: 4, top: 8 })
              .textAlign(TextAlign.Center)

            // 2. 单行输入框（固定高度50，内边距统一）
            TextInput({ text: this.title, placeholder: '请输入标题' })
              .fontSize(16)
              .fontColor(CommonConstants.TEXT_COLOR)
              .backgroundColor(CommonConstants.INPUT_BG)
              .borderRadius(12)
              .padding(15)
              .width(CommonConstants.CARD_WIDTH)
              .height(50)
              .onChange((value: string) => {
                this.title = value;
                if (this.titleError) {
                  this.titleError = '';
                }
              })

            // 3. 错误信息（条件渲染，左对齐红色）
            if (this.titleError) {
              Text(this.titleError)
                .fontSize(12)
                .fontColor(CommonConstants.DANGER_COLOR)
                .width(CommonConstants.CARD_WIDTH)
                .margin({ top: 4 })
                .textAlign(TextAlign.Center) // 左对齐，与日期区一致
            }

            // 4. 字数统计（右对齐）
            Text(`${this.title.length}/100`)
              .fontSize(12)
              .fontColor(this.title.length > 100 ? CommonConstants.DANGER_COLOR : CommonConstants.TEXT_COLOR_SECONDARY)
              .width(CommonConstants.CARD_WIDTH)
              .textAlign(TextAlign.End)
              .margin({ top: 4 })
          }

          Column() {
            // 1. 标题（与简介区完全一致）
            Text('日期 *')
              .fontSize(16)
              .fontWeight('Medium')
              .fontColor(CommonConstants.TEXT_COLOR)
              .width(CommonConstants.CARD_WIDTH)
              .margin({ bottom: 4 })
              .textAlign(TextAlign.Center)

            // 2. 单行输入框（唯一变化：TextInput，且高度固定50）
            TextInput({ text: this.date, placeholder: '请输入日期' })
              .fontSize(16)
              .fontColor(CommonConstants.TEXT_COLOR)
              .backgroundColor(CommonConstants.INPUT_BG)
              .borderRadius(12)
              .padding(15)
              .width(CommonConstants.CARD_WIDTH)
              .height(50)                                               // 单行固定高度
              .onChange((value: string) => {
                this.date = value;
                if (this.dateError) {
                  this.dateError = '';
                }
              })

            // 3. 错误信息（条件渲染，左对齐红色）
            if (this.dateError) {
              Text(this.dateError)
                .fontSize(12)
                .fontColor(CommonConstants.DANGER_COLOR)
                .width(CommonConstants.CARD_WIDTH)
                .margin({ top: 4 })
                .textAlign(TextAlign.Center)
            }

            // 4. 格式提示（放在最下方，左对齐）
            Text('支持格式：2026年6月3日、2026-06-03、2026.06.03、2026/06/03')
              .fontSize(12)
              .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
              .width(CommonConstants.CARD_WIDTH)
              .margin({ top: 4 })
              .textAlign(TextAlign.Center)
          }

          Column() {
            // 简介
            Text('简介 *')
              .fontSize(16)
              .fontWeight('Medium')
              .fontColor(CommonConstants.TEXT_COLOR)
              .width(CommonConstants.CARD_WIDTH)
              .margin({ bottom: 4 })
              .textAlign(TextAlign.Center)

            // 多行输入框
            TextArea({ text: this.summary, placeholder: '请输入简介（50-80字建议）' })
              .fontSize(16)
              .fontColor(CommonConstants.TEXT_COLOR)
              .backgroundColor(CommonConstants.INPUT_BG)
              .borderRadius(12)
              .padding(15)
              .width(CommonConstants.CARD_WIDTH)
              .constraintSize({ minHeight: 100 })
              .onChange((value: string) => {
                this.summary = value;
                if (this.summaryError) {
                  this.summaryError = '';
                }
              })

            if (this.summaryError) {
              Text(this.summaryError)
                .fontSize(12)
                .fontColor(CommonConstants.DANGER_COLOR)
                .width(CommonConstants.CARD_WIDTH)
                .margin({ top: 4 })
                .textAlign(TextAlign.Center)
            }

            // 字数统计（放在输入框右下角）
            Text(`${this.summary.length}/200`)
              .fontSize(12)
              .fontColor(
                this.summary.length > 200 ? CommonConstants.DANGER_COLOR : CommonConstants.TEXT_COLOR_SECONDARY)
              .width(CommonConstants.CARD_WIDTH)
              .textAlign(TextAlign.End)
              .margin({ top: 4 })
          }

          Column() {
            // 1. 标题（与其它区完全一致）
            Text('正文 *')
              .fontSize(16)
              .fontWeight('Medium')
              .fontColor(CommonConstants.TEXT_COLOR)
              .width(CommonConstants.CARD_WIDTH)
              .margin({ bottom: 4 })
              .textAlign(TextAlign.Center)

            // 2. 多行输入框（使用 TextArea，固定高度模拟 rows=6）
            TextArea({ text: this.content, placeholder: '请输入内容（600-1200字建议）' })
              .fontSize(16)
              .fontColor(CommonConstants.TEXT_COLOR)
              .backgroundColor(CommonConstants.INPUT_BG)
              .borderRadius(12)
              .padding(15)
              .width(CommonConstants.CARD_WIDTH)
              .constraintSize({ minHeight: 200 })
              .onChange((value: string) => {
                this.content = value;
                if (this.contentError) {
                  this.contentError = '';
                }
              })

            // 3. 错误信息（左对齐，红色，位于字数统计上方）
            if (this.contentError) {
              Text(this.contentError)
                .fontSize(12)
                .fontColor(CommonConstants.DANGER_COLOR)
                .width(CommonConstants.CARD_WIDTH)
                .margin({ top: 4 })
                .textAlign(TextAlign.Center)
            }

            // 4. 字数统计（右对齐）
            Text(`${this.content.length}/10000`)
              .fontSize(12)
              .fontColor(
                this.content.length > 10000 ? CommonConstants.DANGER_COLOR : CommonConstants.TEXT_COLOR_SECONDARY)
              .width(CommonConstants.CARD_WIDTH)
              .textAlign(TextAlign.End)
              .margin({ top: 4 })
          }

          Row() {
            Text('卡片颜色').fontSize(16).fontWeight('Medium').fontColor(CommonConstants.TEXT_COLOR);
            Row() {
              ForEach(CommonConstants.PRESET_COLORS, (color: string) => {
                Column()
                  .width(36)
                  .height(36)
                  .backgroundColor(color)
                  .borderRadius(18)
                  .border({
                    width: this.selectedColor === color ? 2 : 0,
                    color: this.selectedColor === color ? CommonConstants.THEME_COLOR : Color.Transparent
                  })
                  .margin({ right: 8 })
                  .onClick(() => {
                    this.selectedColor = color;
                  });
              });
            }
          }
          .width(CommonConstants.CARD_WIDTH).alignItems(VerticalAlign.Center).justifyContent(FlexAlign.SpaceBetween)

          Column({ space: 10 }) {
            Button(this.isEditMode ? '保存修改' : '创建笔记')
              .width(CommonConstants.BUTTON_WIDTH)
              .alignSelf(ItemAlign.Center)
              .fontSize(16)
              .fontColor(CommonConstants.TEXT_COLOR_WHITE)
              .fontWeight(FontWeight.Medium)
              .backgroundColor(CommonConstants.THEME_COLOR)
              .borderRadius(20)
              .padding(12)
              .onClick(() => {
                this.saveNote();
              })

            Button('取消')
              .width(CommonConstants.BUTTON_WIDTH)
              .alignSelf(ItemAlign.Center)
              .fontSize(16)
              .fontColor(CommonConstants.THEME_COLOR)
              .fontWeight(FontWeight.Medium)
              .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
              .borderRadius(20)
              .padding(12)
              .onClick(() => {
                this.handleBack();
              })
          }
          .width('100%')
        }
      }
      .width('100%')
      .flexGrow(1)
      .padding({ top: 5, bottom: 84 + safeAreaBottomValue }).scrollBar(BarState.Auto)

      PopupColorPickerComponent({
        isVisible: this.isColorPickerVisible,
        selectedColor: this.selectedColor,
        onColorChange: {
          callback: (color: string) => {
            this.selectedColor = color;
          }
        },
        onClose: {
          callback: () => {
            this.isColorPickerVisible = false;
          }
        }
      })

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
    .width('100%')
    .height('100%')
    .backgroundColor(CommonConstants.BACKGROUND_COLOR)
  }
}

