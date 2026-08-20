/**
 * 路由工具类
 * 功能：封装页面导航相关的工具方法，提供统一的页面跳转接口
 * 特性：
 * - 统一的导航方法封装
 * - 完善的错误处理和日志记录
 * - 支持类型化的路由参数
 * - 简化页面跳转代码
 */

// ============================================
// 模块导入区域
// ============================================

import { router } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

// ============================================
// 常量定义区域
// ============================================

// 日志域标识，用于区分不同模块的日志
const DOMAIN = 0x0000;
// 日志标签，标识当前工具类
const TAG = 'RouterUtils';

// ============================================
// 路由工具类定义
// ============================================

export class RouterUtils {
  // ============================================
  // 导航方法区域
  // ============================================

  /**
   * 页面导航（推入新页面）
   * 功能：跳转到指定页面，并将当前页面压入导航栈
   * 用途：用于正常的页面跳转，可通过返回按钮回到上一页
   * @param page 目标页面路径（如 'ui/pages/EditPage'）
   * @param params 路由参数（可选）
   */
  static async navigateTo<T>(page: string, params?: T): Promise<void> {
    // 参数验证
    if (!page || page.trim() === '') {
      hilog.error(DOMAIN, TAG, 'navigateTo: page path is empty');
      return;
    }

    // 记录导航日志
    hilog.info(DOMAIN, TAG, 'navigateTo: %{public}s, params: %{public}s', page, JSON.stringify(params));

    try {
      await router.pushUrl({
        url: page,
        params: params
      });
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'navigateTo failed: %{public}s', msg);
    }
  }

  /**
   * 返回上一页
   * 功能：从导航栈中弹出当前页面，返回上一页
   * 用途：用于页面返回操作，如点击返回按钮
   */
  static navigateBack(): void {
    try {
      router.back();
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'navigateBack failed: %{public}s', msg);
    }
  }

  /**
   * 替换当前页面
   * 功能：用新页面替换当前页面，不将当前页面压入导航栈
   * 用途：用于登录后跳转、完成操作后跳转等不需要返回的场景
   * @param page 目标页面路径（如 'ui/pages/HomePage'）
   * @param params 路由参数（可选）
   */
  static async replace<T>(page: string, params?: T): Promise<void> {
    // 参数验证
    if (!page || page.trim() === '') {
      hilog.error(DOMAIN, TAG, 'replace: page path is empty');
      return;
    }

    hilog.info(DOMAIN, TAG, 'replace: %{public}s, params: %{public}s', page, JSON.stringify(params));

    try {
      await router.replaceUrl({
        url: page,
        params: params
      });
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'replace failed: %{public}s', msg);
    }
  }

  /**
   * 清除所有页面
   * 功能：清空整个导航栈，只保留当前页面
   * 用途：用于需要重置导航栈的场景，如退出登录后
   */
  static clear(): void {
    try {
      router.clear();
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      hilog.error(DOMAIN, TAG, 'clear failed: %{public}s', msg);
    }
  }
}
