/**
 * 通用常量类
 * 功能：定义应用中使用的通用常量
 * 用途：
 * - 提供主题色、背景色等全局样式常量
 * - 确保样式使用的一致性
 * - 方便样式的统一管理和修改
 */

// ============================================
// 通用常量类定义
// ============================================

/**
 * 阴影选项接口
 * 用途：用于统一管理卡片阴影参数
 */
export interface ShadowConfig {
  color: string;
  radius: number;
  offsetX: number;
  offsetY: number;
}

export default class CommonConstants {
  // ============================================
  // 颜色常量区域
  // ============================================

  /**
   * 预设颜色数组
   * 包含6种预设颜色，用于笔记卡片的颜色选择
   */
  public static readonly PRESET_COLORS: string[] = [
    '#FFD1DC', // 浅粉
    '#DCEDFD', // 淡蓝
    '#E8F5D8', // 薄荷绿
    '#FFF1CF', // 香草黄
    '#E6E0FA', // 薰衣草紫
    '#D7EDF0'// 天空蓝
  ];
  // ============================================
  // 主题样式常量区域
  // ============================================

  /**
   * 主题颜色
   * 用途：用于标题栏、按钮等主要UI元素
   */
  public static readonly THEME_COLOR: string = '#6B7F8A';
  /**
   * 背景颜色
   * 用途：用于页面背景
   */
  public static readonly BACKGROUND_COLOR: string = '#FAFAFA';
  /**
   * 主要文本颜色
   * 用途：用于标题、正文等主要文本
   */
  public static readonly TEXT_COLOR: string = '#333333';
  /**
   * 次要文本颜色
   * 用途：用于辅助文本、提示信息等
   */
  public static readonly TEXT_COLOR_SECONDARY: string = '#888888';
  /**
   * 三级文本颜色（辅助文本）
   * 用途：用于底部元数据、说明文字等
   */
  public static readonly TEXT_COLOR_TERTIARY: string = '#B3B3B3';
  /**
   * 强调文本颜色
   * 用途：用于高亮数据、统计数字等
   */
  public static readonly TEXT_COLOR_EMPHASIS: string = '#6B7F8A';
  /**
   * 白色文字颜色
   * 用途：用于深色背景上的文字
   */
  public static readonly TEXT_COLOR_WHITE: string = '#FFFFFF';
  /**
   * 危险/删除警告色
   * 用途：用于删除、覆盖等带有破坏性风险的操作
   */
  public static readonly DANGER_COLOR: string = '#D98585';
  /**
   * 取消按钮背景色
   * 用途：用于弹窗中的取消、跳过等次要操作背景
   */
  public static readonly CANCEL_BG: string = '#F5F5F5';
  /**
   * 输入框背景色
   * 用途：用于文本输入框、编辑区域等输入控件的背景
   */
  public static readonly INPUT_BG: string = '#EBECF0';
  /**
   * 左滑菜单底板色
   * 用途：用于侧滑菜单露出的底板
   */
  public static readonly SWIPE_PANEL_BG: string = '#F5F6F8';
  /**
   * 分隔线颜色
   * 用途：用于列表项之间的分隔线、边框线等
   */
  public static readonly DIVIDER_COLOR: string = '#E0E0E0';
  /**
   * 今日名言卡片背景色
   * 用途：用于名言卡片的背景
   */
  public static readonly QUOTE_CARD_BG: string = '#FCF7EF';
  /**
   * 学习看板外层背景色
   * 用途：用于学习数据看板卡片的背景
   */
  public static readonly STATS_CARD_BG: string = '#F7F7F6';
  /**
   * 日历热力图可点击按钮背景色
   * 用途：用于月份切换箭头的可点击状态
   */
  public static readonly CALENDAR_BUTTON_BG: string = 'rgba(255, 255, 255, 0.2)';
  /**
   * 日历热力图禁用按钮背景色
   * 用途：用于月份切换箭头的禁用状态
   */
  public static readonly CALENDAR_BUTTON_DISABLED_BG: string = 'rgba(255, 255, 255, 0.1)';
  /**
   * 默认阴影颜色
   * 用途：用于按钮、卡片等通用阴影
   */
  public static readonly SHADOW_DEFAULT: string = '#000000';
  /**
   * 浅色背景卡片阴影
   * 用途：用于今日名言、学习看板外层、学习日历等浅色背景卡片
   */
  public static readonly SHADOW_LIGHT_BG: ShadowConfig = {
    color: 'rgba(0, 0, 0, 0.15)',
    radius: 6,
    offsetX: 0,
    offsetY: 4
  };
  /**
   * 彩色背景卡片阴影
   * 用途：用于随机笔记、分类月份、MonthDetail 卡片等彩色背景卡片
   */
  public static readonly SHADOW_COLOR_BG: ShadowConfig = {
    color: 'rgba(0, 0, 0, 0.12)',
    radius: 10,
    offsetX: 0,
    offsetY: 5
  };
  // ============================================
  // 色系常量区域
  // ============================================

  /**
   * 大卡片柔和色（6种）
   * 用途：用于大卡片模式、数据块背景等大面积色块
   * 索引与 SMALL_CARD_COLORS 一一对应
   */
  public static readonly LARGE_CARD_COLORS: string[] = [
    '#FFE1EB', // 柔粉
    '#EBF5FF', // 柔蓝
    '#F5FAEB', // 柔绿
    '#FFF8E6', // 柔黄
    '#F2F0FF', // 柔紫
    '#EBF5F8'// 柔青
  ];
  /**
   * 正文页极淡色（6种）
   * 用途：用于长篇阅读背景
   * 索引与 SMALL_CARD_COLORS 一一对应
   */
  public static readonly PAGE_BG_COLORS: string[] = [
    '#FEF5F8', // 极淡粉
    '#F9FCFE', // 极淡蓝
    '#FCFEFA', // 极淡绿
    '#FFFDF8', // 极淡黄
    '#FBFAFE', // 极淡紫
    '#FCFDFE'// 极淡青
  ];
  // ============================================
  // 学习日历热力图颜色常量
  // ============================================

  /**
   * 日历热力图6级颜色（马卡龙色系）
   * 取代原有的绿-红渐变方案
   */
  public static readonly CALENDAR_HEATMAP_COLORS: string[] = [
    '#F2F4F6', // 等级1：0条（极浅灰）
    '#D7EDF0', // 等级2：1条（淡蓝）
    '#E8DCF5', // 等级3：2-3条（蓝紫过渡）
    '#FFD1DC', // 等级4：4-5条（浅粉）
    '#F2C1CD', // 等级5：6-9条（柔和暗粉）
    '#D9A5B6'// 等级6：10+条（柔雾深粉）
  ];
  // ============================================
  // 布局宽度常量区域
  // ============================================

  /**
   * 标准内容卡片 / 输入框 / 主按钮宽度
   * 用途：用于笔记卡片、月份卡片、输入框、主操作按钮等
   */
  public static readonly CARD_WIDTH: string = '90%';
  /**
   * 首页大卡片宽度
   * 用途：HomePage 学习看板、随机一条、最新笔记、今日名言等大卡片
   */
  public static readonly HOME_CARD_WIDTH: string = '95%';
  /**
   * 弹窗 / 对话框宽度
   * 用途：ConfirmDialog、导出选项、冲突处理、设置弹窗等
   */
  public static readonly MODAL_WIDTH: string = '85%';
  /**
   * 标准按钮宽度
   * 用途：创建/保存、取消等标准操作按钮
   */
  public static readonly BUTTON_WIDTH: string = '90%';
  /**
   * 表单输入框宽度
   * 用途：QuoteEditPage 名言内容/作者输入框
   */
  public static readonly FORM_INPUT_WIDTH: string = '95%';
  /**
   * 成对按钮宽度
   * 用途：ConfirmDialog 取消/确认、导出选项取消/确定
   */
  public static readonly BUTTON_PAIR_WIDTH: string = '48%';
  /**
   * 三按钮组宽度
   * 用途：冲突处理三按钮、设置频率按钮
   */
  public static readonly BUTTON_TRIPLE_WIDTH: string = '30%';
  /**
   * 侧边栏宽度
   * 用途：CategoryPage 年份选择侧边栏
   */
  public static readonly SIDEBAR_WIDTH: string = '40%';
  /**
   * 底部导航面板宽度
   * 用途：BottomNavigationComponent 底部弹出面板
   */
  public static readonly BOTTOM_PANEL_WIDTH: string = '90%';
  /**
   * 搜索框宽度
   * 用途：SearchComponent 搜索输入框
   */
  public static readonly SEARCH_INPUT_WIDTH: string = '85%';
  /**
   * 进度弹窗宽度
   * 用途：导入导出进度弹窗
   */
  public static readonly PROGRESS_MODAL_WIDTH: string = '80%';
  /**
   * 侧边栏头部文本宽度
   * 用途：CategoryPage 侧边栏年份标题文本
   */
  public static readonly SIDEBAR_HEADER_TEXT_WIDTH: string = '80%';
}
