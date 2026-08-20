/**
 * StatsCardComponent — 学习数据看板组件
 * 职责：展示累计笔记、本周新增、连续打卡三个统计数字
 *
 * 使用方：HomePage 学习数据统计区域
 * 初始化：由调用方通过 @Prop 传入 statsData
 */

import CommonConstants from '../../constants/CommonConstants';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { StatsData } from '../../data/model/DataModel';

const DOMAIN = 0x0000;
const TAG = 'StatsCardComponent';

@Component
export struct StatsCardComponent {
  @Prop @Watch('onStatsDataChanged') statsData: StatsData = {
    totalNotes: 0,
    weeklyNew: 0,
    consecutiveDays: 0
  };
  private colors: string[] = [];

  /**
   * 组件出现时触发
   * 随机选取 3 种背景色用于统计卡片
   */
  aboutToAppear() {
    this.colors = this.pickRandomColors();
    hilog.info(DOMAIN, TAG, 'aboutToAppear: totalNotes=%{public}d, weeklyNew=%{public}d, consecutiveDays=%{public}d',
      this.statsData.totalNotes, this.statsData.weeklyNew, this.statsData.consecutiveDays);
  }

  /**
   * 监听 statsData 状态变化
   * 记录统计数据变化，用于调试 UI 渲染时机
   */
  private onStatsDataChanged() {
    hilog.info(DOMAIN, TAG, 'statsData变化: totalNotes=%{public}d, weeklyNew=%{public}d, consecutiveDays=%{public}d',
      this.statsData.totalNotes, this.statsData.weeklyNew, this.statsData.consecutiveDays);
  }

  /**
   * 随机选取不重复的背景色
   * 从 LARGE_CARD_COLORS 中随机取 3 种颜色
   * @returns 3 种颜色数组
   */
  private pickRandomColors(): string[] {
    const source: string[] = [...CommonConstants.LARGE_CARD_COLORS];
    const result: string[] = [];
    for (let i = 0; i < 3; i++) {
      const idx = Math.floor(Math.random() * source.length);
      result.push(source[idx]);
      source.splice(idx, 1);
    }
    return result;
  }

  /**
   * 组件构建
   * 渲染学习数据看板：累计笔记、本周新增、连续打卡三张统计卡片
   */
  build() {
    Column() {
      Text('学习数据')
        .fontSize(18)
        .fontWeight('Medium')
        .fontColor(CommonConstants.TEXT_COLOR)
        .margin({ bottom: 12 });

      Row({ space: 10 }) {
        // 累计笔记卡片
        Column() {
          Text(this.statsData.totalNotes.toString())
            .fontSize(24)
            .fontWeight('Bold')
            .fontColor(CommonConstants.TEXT_COLOR_EMPHASIS)
            .margin({ bottom: 4 });

          Text('累计笔记')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
            .opacity(0.9);
        }
        .layoutWeight(1)
        .aspectRatio(1)
        .backgroundColor(this.colors[0])
        .borderRadius(10)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .shadow({
          color: 'rgba(0, 0, 0, 0.12)',
          radius: 4,
          offsetX: 0,
          offsetY: 2
        });

        // 本周新增卡片
        Column() {
          Text(this.statsData.weeklyNew.toString())
            .fontSize(24)
            .fontWeight('Bold')
            .fontColor(CommonConstants.TEXT_COLOR_EMPHASIS)
            .margin({ bottom: 4 });

          Text('本周新增')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
            .opacity(0.9);
        }
        .layoutWeight(1)
        .aspectRatio(1)
        .backgroundColor(this.colors[1])
        .borderRadius(10)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .shadow({
          color: 'rgba(0, 0, 0, 0.12)',
          radius: 4,
          offsetX: 0,
          offsetY: 2
        });

        // 连续打卡卡片
        Column() {
          Text(this.statsData.consecutiveDays.toString())
            .fontSize(24)
            .fontWeight('Bold')
            .fontColor(CommonConstants.TEXT_COLOR_EMPHASIS)
            .margin({ bottom: 4 });

          Text('连续打卡')
            .fontSize(12)
            .fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
            .opacity(0.9);
        }
        .layoutWeight(1)
        .aspectRatio(1)
        .backgroundColor(this.colors[2])
        .borderRadius(10)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .shadow({
          color: 'rgba(0, 0, 0, 0.12)',
          radius: 4,
          offsetX: 0,
          offsetY: 2
        });
      }
      .width('100%')
      .padding(12)
      .backgroundColor(CommonConstants.STATS_CARD_BG)
      .borderRadius(15)
      .shadow({
        color: 'rgba(0, 0, 0, 0.15)',
        radius: 6,
        offsetX: 0,
        offsetY: 4
      });
    }
  }
}
