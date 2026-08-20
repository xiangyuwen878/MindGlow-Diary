/**
 * MainPage — 应用入口主页面
 * 职责：管理底部导航切换和子页面展示，协调 HomePage 与 CategoryPage 的生命周期与刷新
 *
 * 使用方：应用启动后自动挂载，无其他调用方
 * 初始化：由系统启动流程自动创建，无需手动初始化
 */

import CommonConstants from '../../constants/CommonConstants';
import { BottomNavigationComponent } from '../components/BottomNavigationComponent';
import { HomePage } from './HomePage';
import { CategoryPage } from './CategoryPage';
import { safeAreaTopValue } from '../../entryability/EntryAbility';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'MainPage';

@Entry
@Component
struct MainPage {
  /** 当前底部导航选中索引（0=首页，1=分类页） */
  @State currentIndex: number = 0;
  /** 安全区域顶部高度（由 EntryAbility 提供） */
  @State safeAreaTop: number = safeAreaTopValue;
  /** 页面显示刷新触发器（每次 onPageShow 递增，通知子页面刷新） */
  @State refreshTrigger: number = 0;
  /** 底部导航栏可见性（由子页面控制） */
  @Provide bottomNavVisible: boolean = true;
  /** 搜索退出触发器（切换回首页时递增，通知 SearchAreaComponent 退出搜索） */
  @Provide searchExitTrigger: number = 0;

  /**
   * 页面出现时触发
   * 初始化 safeAreaTop 并记录页面显示日志
   */
  aboutToAppear() {
    this.safeAreaTop = safeAreaTopValue;
    hilog.info(DOMAIN, TAG, 'aboutToAppear');
  }

  /**
   * 页面显示时触发
   * 递增 refreshTrigger 以触发子页面刷新
   */
  onPageShow() {
    const newVal = this.refreshTrigger + 1;
    hilog.info(DOMAIN, TAG, 'onPageShow: refreshTrigger %{public}d -> %{public}d', this.refreshTrigger, newVal);
    this.refreshTrigger = newVal;
  }

  /**
   * 页面构建
   * 渲染页面 UI，包含：首页、分类页、底部导航栏
   * 通过 currentIndex 控制当前显示的页面
   */
  build() {
    Stack() {
      HomePage({
        isActiveTab: this.currentIndex === 0,
        refreshTrigger: this.refreshTrigger,
        searchExitTrigger: this.searchExitTrigger
      })
        .visibility(this.currentIndex === 0 ? Visibility.Visible : Visibility.Hidden)

      CategoryPage({ isActiveTab: this.currentIndex === 1, refreshTrigger: this.refreshTrigger })
        .visibility(this.currentIndex === 1 ? Visibility.Visible : Visibility.Hidden)

      BottomNavigationComponent({
        currentIndex: this.currentIndex,
        visible: this.bottomNavVisible,
        onTabChange: {
          callback: (index: number) => {
            this.currentIndex = index;
            if (index === 0) {
              this.searchExitTrigger++;
              hilog.info(DOMAIN, TAG, 'Tab切换到首页，触发搜索退出: searchExitTrigger=%{public}d',
                this.searchExitTrigger);
            }
          }
        }
      })
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.safeAreaTop })
    .backgroundColor(CommonConstants.BACKGROUND_COLOR)
  }
}
