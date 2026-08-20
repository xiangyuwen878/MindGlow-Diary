/**
 * 应用入口能力类
 * 职责：应用生命周期管理、窗口初始化、页面加载
 *
 * 生命周期：onCreate → onWindowStageCreate → onForeground ↔ onBackground → onWindowStageDestroy → onDestroy
 * 关联页面：MainPage（主页面）
 */

import { UIAbility, Want, AbilityConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';

export let safeAreaTopValue: number = 0;

export let safeAreaBottomValue: number = 0;

export default class EntryAbility extends UIAbility {
  onCreate(_want: Want, _launchParam: AbilityConstant.LaunchParam) {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onCreate');
  }

  onDestroy() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onDestroy');
  }

  async onWindowStageCreate(windowStage: window.WindowStage) {
    hilog.info(DOMAIN, TAG, 'onWindowStageCreate');
    await this.setImmersiveFullScreen(windowStage);
    await this.launchApplication(windowStage);
  }

  /**
   * 设置沉浸式全屏并计算安全区域
   * 获取系统避让区域（刘海屏、底部指示条），转换为 vp 单位后存入全局变量
   * @param windowStage 窗口 stage 实例
   */
  private async setImmersiveFullScreen(windowStage: window.WindowStage) {
    try {
      const windowClass = await windowStage.getMainWindow();
      await windowClass.setWindowLayoutFullScreen(true);
      const avoidArea = await windowClass.getAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const topHeight = avoidArea?.topRect?.height || 0;
      const bottomHeight = avoidArea?.bottomRect?.height || 0;
      safeAreaTopValue = px2vp(topHeight);
      safeAreaBottomValue = px2vp(bottomHeight);
      hilog.info(DOMAIN, TAG, 'safeAreaTop: %{public}d px -> %{public}d vp, bottom: %{public}d px -> %{public}d vp',
        topHeight, safeAreaTopValue, bottomHeight, safeAreaBottomValue);
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'setImmersiveFullScreen failed: %{public}s', msg);
    }
  }

  onWindowStageDestroy() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onWindowStageDestroy');
  }

  onForeground() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onForeground');
  }

  onBackground() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onBackground');
  }

  /**
   * 加载主页面
   * 将 MainPage 加载到窗口 stage 中作为应用入口
   * @param windowStage 窗口 stage 实例
   */
  private async launchApplication(windowStage: window.WindowStage) {
    try {
      await windowStage.loadContent('ui/pages/MainPage');
      hilog.info(DOMAIN, TAG, 'MainPage loaded');
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      hilog.error(DOMAIN, TAG, 'launchApplication failed: %{public}s', msg);
    }
  }
}
