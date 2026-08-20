/**
 * ColorUtils — 颜色工具类
 * 职责：提供预设颜色的随机选择、索引获取及色系映射
 *
 * 使用方：MemoService、QuoteService、SeedData、所有笔记卡片组件
 * 初始化：无初始化逻辑，静态方法直接调用
 */

// ==================== 模块导入区域 ====================

import CommonConstants from '../constants/CommonConstants';

// ==================== 颜色工具类定义 ====================

export class ColorUtils {
  // ==================== 工具方法区域 ====================

  /**
   * 随机选择一个预设颜色
   * 功能：从预设颜色数组中随机选择一个颜色
   * 用途：为新创建的笔记卡片随机分配颜色
   * @returns 随机选择的颜色十六进制值
   */
  public static getRandomColor(): string {
    const colors = CommonConstants.PRESET_COLORS;
    const randomIndex = Math.floor(Math.random() * colors.length);
    return colors[randomIndex];
  }

  /**
   * 根据索引获取预设颜色
   * 功能：根据指定的索引从预设颜色数组中获取对应的颜色
   * 用途：确保颜色选择的一致性，当需要固定颜色时使用
   * @param index 颜色索引（从0开始）
   * @returns 对应索引的颜色十六进制值，如果索引无效则返回第一个颜色
   */
  public static getColorByIndex(index: number): string {
    const colors = CommonConstants.PRESET_COLORS;
    if (index >= 0 && index < colors.length) {
      return colors[index];
    }
    return colors[0]; // 默认返回第一个颜色作为fallback
  }

  /**
   * 根据小卡片颜色索引获取对应色系
   * 功能：根据笔记分配的小卡片颜色索引，获取对应的大卡片柔和色或正文页极淡色
   * 用途：确保笔记在不同显示模式下使用同色系的不同明度版本
   * @param colorIndex 小卡片颜色索引（0-5）
   * @param level 色系级别：'small' | 'large' | 'page'
   * @returns 对应色系的颜色值，如果索引无效则返回第一个颜色
   */
  public static getColorByIndexLevel(colorIndex: number, level: 'small' | 'large' | 'page'): string {
    switch (level) {
      case 'small':
        return CommonConstants.PRESET_COLORS[colorIndex] || CommonConstants.PRESET_COLORS[0];
      case 'large':
        return CommonConstants.LARGE_CARD_COLORS[colorIndex] || CommonConstants.LARGE_CARD_COLORS[0];
      case 'page':
        return CommonConstants.PAGE_BG_COLORS[colorIndex] || CommonConstants.PAGE_BG_COLORS[0];
    }
  }
}