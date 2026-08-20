/**
 * 弹出式颜色选择器组件
 * 功能：提供从底部弹出的颜色选择面板
 * 用途：用于笔记编辑页面的颜色选择功能
 */

// ============================================
// 模块导入区域
// ============================================

import CommonConstants from '../../constants/CommonConstants';

// ============================================
// 接口定义区域
// ============================================

/**
 * 颜色变化回调接口
 * 功能：定义颜色变化时的回调函数类型
 */
export interface ColorChangeCallback {
  callback: (color: string) => void;
}

/**
 * 关闭回调接口
 * 功能：定义关闭时的回调函数类型
 */
export interface CloseCallback {
  callback: () => void;
}

/**
 * 弹出式颜色选择器属性接口
 * 功能：定义弹出式颜色选择器的属性
 */
export interface PopupColorPickerProps {
  isVisible: boolean; // 是否可见
  selectedColor: string; // 当前选中的颜色
  onColorChange: ColorChangeCallback; // 颜色变化回调
  onClose: CloseCallback; // 关闭回调
}

// ============================================
// 组件定义区域
// ============================================

/**
 * 弹出式颜色选择器组件
 * 功能：提供颜色选择界面
 */
@Component
export struct PopupColorPickerComponent {
  // ============================================
  // 属性区域
  // ============================================

  /** 是否可见 */
  @Prop isVisible: boolean;
  /** 当前选中的颜色 */
  @Prop selectedColor: string;
  /** 颜色变化回调 */
  @Prop onColorChange: ColorChangeCallback = {
    callback: () => {
    }
  };
  /** 关闭回调 */
  @Prop onClose: CloseCallback = {
    callback: () => {
    }
  };
  /** 颜色列表 */
  private colors: string[] = CommonConstants.PRESET_COLORS;

  // ============================================
  // UI构建方法区域
  // ============================================

  /**
   * 构建组件UI
   * 功能：渲染颜色选择器界面
   */
  build() {
    if (this.isVisible) {
      // 背景遮罩
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor('rgba(0, 0, 0, 0.5)')
      .position({ x: 0, y: 0 })
      .zIndex(9)
      .onClick(() => {
        // 点击背景关闭
        if (this.onClose && this.onClose.callback) {
          this.onClose.callback();
        }
      });

      // 颜色选择面板
      Column() {
        Text('选择颜色')
          .fontSize(18)
          .fontWeight('Medium')
          .fontColor(CommonConstants.TEXT_COLOR)
          .margin({ bottom: 16 });

        Row() {
          ForEach(this.colors, (color: string) => {
            Column() {
              Stack() {
                // 颜色圆形
                Circle()
                  .width(48)
                  .height(48)
                  .fill(color);
                // 选中状态指示器 - 主题色细环
                if (this.selectedColor === color) {
                  Circle()
                    .width(52)
                    .height(52)
                    .fill('transparent')
                    .stroke(CommonConstants.THEME_COLOR)
                    .strokeWidth(2);
                }
              }
              .onClick(() => {
                // 选择颜色并关闭
                if (this.onColorChange && this.onColorChange.callback) {
                  this.onColorChange.callback(color);
                }
                if (this.onClose && this.onClose.callback) {
                  this.onClose.callback();
                }
              });

              // 颜色值文本
              Text(color)
                .fontSize(12)
                .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                .margin({ top: 4 });
            }
            .alignItems(HorizontalAlign.Center)
            .width('16.6%');
          });
        }
        .width('100%');

        // 取消按钮
        Button() {
          Text('取消')
            .fontSize(16)
            .fontColor(CommonConstants.THEME_COLOR);
        }
        .width('100%')
        .height(48)
        .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
        .borderRadius(8)
        .margin({ top: 24 })
        .onClick(() => {
          // 关闭选择器
          if (this.onClose && this.onClose.callback) {
            this.onClose.callback();
          }
        });
      }
      .width('100%')
      .height('20%')
      .padding({
        top: 16,
        left: 16,
        right: 16,
        bottom: 0
      })
      .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
      .borderRadius({ topLeft: 16, topRight: 16 })
      .position({ y: '80%' })
      .zIndex(10)
      .animation({
        duration: 300,
        curve: 'EaseInOut'
      });
    }
  }
}

