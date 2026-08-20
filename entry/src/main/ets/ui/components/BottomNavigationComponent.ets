/**
 * BottomNavigationComponent — 底部导航栏组件
 * 职责：提供应用底部导航功能，支持首页和分类页切换
 *
 * 使用方：MainPage
 * 初始化：由调用方通过 @Prop 传入 currentIndex 和 onTabChange
 */

import CommonConstants from '../../constants/CommonConstants';

// ==================== 接口定义区域 ====================

/**
 * Tab切换回调接口
 * 功能：定义Tab切换时的回调函数类型
 */
export interface TabChangeCallback {
  callback: (index: number) => void;
}

/**
 * 底部导航栏属性接口
 * 功能：定义底部导航栏的属性
 */
export interface BottomNavigationProps {
  currentIndex: number; // 当前选中的Tab索引
  onTabChange?: TabChangeCallback; // Tab切换回调函数
  visible?: boolean; // 是否显示
}

/**
 * Tab项接口
 * 功能：定义Tab项的数据结构
 */
interface TabItem {
  name: string; // Tab名称
  icon: string; // Tab图标标识
}

// ==================== 组件定义区域 ====================

@Component
export struct BottomNavigationComponent {
  // ==================== 属性区域 ====================

  /** 当前选中的Tab索引 */
  @Prop currentIndex: number;
  /** Tab切换回调函数 */
  @Prop onTabChange: TabChangeCallback = {
    callback: () => {
    }
  };
  /** 是否显示 */
  @Prop visible: boolean = true;
  /** Tab项列表 */
  private tabs: TabItem[] = [
    { name: '首页', icon: 'home' },
    { name: '分类', icon: 'category' }
  ];

  // ==================== 构造方法区域 ====================

  /**
   * 构造方法
   * @param props 底部导航栏属性
   */
  constructor(props: BottomNavigationProps) {
    super();
    this.currentIndex = props.currentIndex;
    if (props.onTabChange) {
      this.onTabChange = props.onTabChange;
    }
    if (props.visible !== undefined) {
      this.visible = props.visible;
    }
  }

  // ==================== UI构建方法区域 ====================

  /**
   * 构建组件UI
   * 功能：渲染底部导航栏界面
   */
  build() {
    if (this.visible) {
      Column() {
        Row() {
          ForEach(this.tabs, (tab: TabItem, index: number) => {
            Column() {
              if (index === 0) {
                Column() {
                  Rect()
                    .width(12)
                    .height(9)
                    .fill(
                      index === this.currentIndex ? CommonConstants.THEME_COLOR : CommonConstants.TEXT_COLOR_TERTIARY);
                  Row() {
                    Rect()
                      .width(4)
                      .height(7)
                      .fill(index === this.currentIndex ? CommonConstants.THEME_COLOR :
                        CommonConstants.TEXT_COLOR_TERTIARY);
                    Rect()
                      .width(4)
                      .height(7)
                      .fill(
                        index === this.currentIndex ? CommonConstants.THEME_COLOR : CommonConstants.TEXT_COLOR_TERTIARY)
                      .margin({ left: 4 });
                  }
                  .margin({ top: 2 });
                }
                .width(20)
                .height(20)
                .alignItems(HorizontalAlign.Center)
                .justifyContent(FlexAlign.Center);
              } else {
                Column() {
                  Rect()
                    .width(14)
                    .height(2)
                    .fill(
                      index === this.currentIndex ? CommonConstants.THEME_COLOR : CommonConstants.TEXT_COLOR_TERTIARY);
                  Rect()
                    .width(14)
                    .height(2)
                    .fill(
                      index === this.currentIndex ? CommonConstants.THEME_COLOR : CommonConstants.TEXT_COLOR_TERTIARY)
                    .margin({ top: 4 });
                  Rect()
                    .width(14)
                    .height(2)
                    .fill(
                      index === this.currentIndex ? CommonConstants.THEME_COLOR : CommonConstants.TEXT_COLOR_TERTIARY)
                    .margin({ top: 4 });
                }
                .width(20)
                .height(20)
                .alignItems(HorizontalAlign.Center)
                .justifyContent(FlexAlign.Center);
              }
              Text(tab.name)
                .fontSize(12)
                .fontColor(
                  index === this.currentIndex ? CommonConstants.THEME_COLOR : CommonConstants.TEXT_COLOR_TERTIARY)
                .margin({ top: 4 })
                .padding({ bottom: 2 });
            }
            .width('50%')
            .height('100%')
            .alignItems(HorizontalAlign.Center)
            .justifyContent(FlexAlign.Center)
            .padding({ bottom: 1 })
            .onClick(() => {
              if (this.onTabChange && this.onTabChange.callback) {
                this.onTabChange.callback(index);
              }
            });
          });
        }
        .width(CommonConstants.BOTTOM_PANEL_WIDTH)
        .height(50)
        .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
        .borderRadius(30)
        .shadow({
          radius: 2,
          color: 'rgba(0, 0, 0, 0.04)',
          offsetX: 0,
          offsetY: 1
        })
      }
      .width('100%')
      .height(70)
      .backgroundColor(CommonConstants.SWIPE_PANEL_BG)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .position({
        bottom: 0,
        left: 0
      })
      .zIndex(100);
    }
  }
}
