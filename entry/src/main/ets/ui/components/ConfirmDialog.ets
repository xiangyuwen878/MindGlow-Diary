/**
 * ConfirmDialog — 通用确认弹窗组件
 * 职责：统一的居中确认对话框，支持自定义标题、提示文案、按钮文字和确认按钮颜色
 *
 * 使用方：所有需要用户二次确认的页面和组件
 * 初始化：由调用方通过 @Prop 传入 visible 控制显示，无需额外初始化
 */

import CommonConstants from '../../constants/CommonConstants';

@Component
export struct ConfirmDialog {
  /** 弹窗显示/隐藏状态，由调用方控制 */
  @Prop visible: boolean = false;
  /** 弹窗标题 */
  @Prop title: string = '';
  /** 弹窗提示文案 */
  @Prop message: string = '';
  /** 取消按钮文字 */
  @Prop cancelText: string = '取消';
  /** 确认按钮文字 */
  @Prop confirmText: string = '确认';
  /** 确认按钮背景色，默认使用危险色 */
  @Prop confirmColor: string = CommonConstants.DANGER_COLOR;
  /** 取消回调，点击遮罩层或取消按钮时触发 */
  onCancel: () => void = () => {
  };
  /** 确认回调，点击确认按钮时触发 */
  onConfirm: () => void = () => {
  };

  /**
   * 组件构建
   * 渲染居中确认弹窗：遮罩层 + 弹窗内容（标题、提示、取消/确认按钮）
   */
  build() {
    if (this.visible) {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor('rgba(0, 0, 0, 0.5)')
      .position({ x: 0, y: 0 })
      .zIndex(12)
      .onClick(() => {
        this.onCancel();
      })

      Column() {
        Text(this.title)
          .fontSize(18).fontWeight('Bold')
          .fontColor(CommonConstants.TEXT_COLOR)
          .margin({ bottom: 12 })

        Text(this.message)
          .fontSize(16)
          .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
          .textAlign(TextAlign.Center)
          .margin({ bottom: 24 })

        Row() {
          Button() {
            Text(this.cancelText)
              .fontSize(16)
              .fontColor(CommonConstants.THEME_COLOR)
          }
          .width(CommonConstants.BUTTON_PAIR_WIDTH)
          .height(40)
          .backgroundColor(CommonConstants.CANCEL_BG)
          .borderRadius(20)
          .onClick(() => {
            this.onCancel();
          })

          Button() {
            Text(this.confirmText)
              .fontSize(16)
              .fontColor(CommonConstants.TEXT_COLOR_WHITE)
          }
          .width(CommonConstants.BUTTON_PAIR_WIDTH)
          .height(40)
          .backgroundColor(this.confirmColor)
          .borderRadius(20)
          .onClick(() => {
            this.onConfirm();
          })
        }
        .width('100%').justifyContent(FlexAlign.SpaceBetween)
      }
      .width(CommonConstants.MODAL_WIDTH)
      .padding(20)
      .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
      .borderRadius(12)
      .position({ x: '10%', y: '40%' })
      .zIndex(12)
    }
  }
}
