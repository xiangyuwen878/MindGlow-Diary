/**
 * DetailPage — 笔记详情页面
 * 职责：展示笔记完整内容，支持编辑、删除、分享到图库
 *
 * 使用方：HomePage 笔记卡片、SearchResultsView 搜索结果项
 * 初始化：由路由参数 id 加载数据，自行初始化 MemoService
 */

import CommonConstants from '../../constants/CommonConstants';
import { ColorUtils } from '../../utils/ColorUtils';
import { safeAreaTopValue, safeAreaBottomValue } from '../../entryability/EntryAbility';
import { RouterUtils } from '../../utils/RouterUtils';
import { Memo } from '../../data/model/DataModel';
import { DetailRouteParams, EditRouteParams } from '../../constants/RouterParams';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { promptAction, router, componentSnapshot } from '@kit.ArkUI';
import { OperationType, EventData } from '../../store/types';
import { appStateManager, AppStateKeys } from '../../utils/AppStateManager';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { ShareImageCardComponent } from '../components/ShareImageCardComponent';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { MemoService } from '../../services/MemoService';
import { DateUtils } from '../../utils/DateUtils';

const DOMAIN = 0x0000;
const TAG = 'DetailPage';

/**
 * 分享页面信息接口
 * 用于计算笔记分享图片的分页信息
 */
interface SharePageInfo {
  showSummary: boolean;
  showTime: boolean;
  content: string;
  maxLines: number;
}

/**
 * 安全显示 Toast 提示
 * @param message 提示内容
 */
function safeShowToast(message: string): void {
  try {
    promptAction.showToast({ message, duration: 2000 });
  } catch (e) {
    hilog.error(DOMAIN, TAG, 'safeShowToast failed');
  }
}

/**
 * 笔记详情页面
 * 职责：展示笔记完整内容，支持编辑、删除、分享到图库
 */
@Entry
@Component
export struct DetailPage {
  /** 当前笔记数据 */
  @State note: Memo | null = null;
  /** 更多功能菜单是否显示 */
  @State showMenu: boolean = false;
  /** 删除确认弹窗是否显示 */
  @State showDeleteConfirm: boolean = false;
  /** 是否正在加载笔记数据 */
  @State isLoading: boolean = true;
  /** 是否正在生成分享图片 */
  @State isShareLoading: boolean = false;
  /** 分享卡片标题 */
  @State shareCardTitle: string = '';
  /** 分享卡片简介 */
  @State shareCardSummary: string = '';
  /** 分享卡片正文 */
  @State shareCardContent: string = '';
  /** 分享卡片创建时间文本 */
  @State shareCardCreateTime: string = '';
  /** 分享卡片更新时间文本 */
  @State shareCardUpdateTime: string = '';
  /** 分享卡片是否显示简介 */
  @State shareCardShowSummary: boolean = true;
  /** 分享卡片是否显示时间 */
  @State shareCardShowTime: boolean = false;
  /** 分享卡片正文最大行数 */
  @State shareCardMaxLines: number = 100;
  /** 分享卡片背景色（根据笔记卡片颜色计算） */
  @State shareCardBgColor: string = '';
  /** 笔记服务单例 */
  private memoService: MemoService = MemoService.getInstance();
  /** 应用上下文 */
  private context: common.Context | null = null;
  /** 数据变更事件回调（用于笔记更新后自动刷新） */
  private dataChangedCallback = (eventData?: EventData) => {
    if (eventData) {
      this.handleDataChanged(eventData);
    }
  };

  /**
   * 页面显示时触发（生命周期钩子）
   * 获取上下文、加载笔记数据、订阅数据变更事件
   */
  aboutToAppear() {
    this.context = getContext(this) as common.Context;
    this.loadNoteData();
    appStateManager.on('dataChanged', this.dataChangedCallback);
  }

  /**
   * 页面消失时触发（生命周期钩子）
   * 取消订阅数据变更事件
   */
  aboutToDisappear() {
    appStateManager.off('dataChanged', this.dataChangedCallback);
  }

  /**
   * 页面显示时触发
   * 检查是否需要刷新（由 AppStore 的刷新标志控制）
   */
  onPageShow() {
    if (appStateManager.getRefreshNeeded(AppStateKeys.DETAIL_REFRESH_NEEDED)) {
      this.loadNoteData();
      appStateManager.clearRefreshNeeded(AppStateKeys.DETAIL_REFRESH_NEEDED);
    }
  }

  /**
   * 处理数据变更事件
   * 当笔记被更新时延迟刷新页面数据
   * @param eventData 事件数据，包含操作类型和数据 ID
   */
  private handleDataChanged(eventData: EventData) {
    if (eventData.operation === OperationType.UPDATE && eventData.dataId === this.note?.id) {
      setTimeout(() => {
        this.loadNoteData();
      }, 100);
    }
  }

  /**
   * 加载笔记数据
   * 根据路由参数中的 id 从 MemoService 获取笔记详情
   */
  private async loadNoteData() {
    this.isLoading = true;
    try {
      await this.memoService.init(this.context);
      const params = router.getParams() as DetailRouteParams;
      if (params && params.id) {
        await this.memoService.updateLastViewTime(params.id);
        const memo = await this.memoService.getMemoById(params.id);
        if (memo) {
          this.note = memo;
        } else {
          safeShowToast('笔记不存在');
          this.handleBack();
        }
      }
    } catch (error) {
      safeShowToast('加载数据失败');
      this.handleBack();
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 返回上一页
   */
  private handleBack() {
    router.back();
  }

  /**
   * 格式化时间戳为中文日期
   * @param timestamp 时间戳
   * @returns 格式化后的日期字符串
   */
  private formatDate(timestamp: number): string {
    return DateUtils.formatToChinese(timestamp);
  }

  /**
   * 编辑笔记
   * 跳转到编辑页面
   */
  private handleEdit() {
    if (this.note) {
      RouterUtils.navigateTo<EditRouteParams>('ui/pages/EditPage', { id: this.note.id });
    }
    this.showMenu = false;
  }

  /**
   * 删除笔记
   * 显示删除确认弹窗
   */
  private handleDelete() {
    this.showMenu = false;
    this.showDeleteConfirm = true;
  }

  /**
   * 确认删除笔记
   * 调用 MemoService 删除，成功后返回上一页
   */
  private async confirmDelete() {
    if (!this.note) {
      return;
    }
    try {
      await this.memoService.deleteMemo(this.note.id);
      safeShowToast('删除成功');
      this.showDeleteConfirm = false;
      this.handleBack();
    } catch (error) {
      safeShowToast('删除失败');
      this.showDeleteConfirm = false;
    }
  }

  /**
   * 取消删除
   * 关闭删除确认弹窗
   */
  private cancelDelete() {
    this.showDeleteConfirm = false;
  }

  /**
   * 获取页面背景色
   * 根据笔记卡片颜色计算页面背景色
   * @returns 背景色字符串
   */
  private getPageBgColor(): string {
    if (!this.note) {
      return CommonConstants.PAGE_BG_COLORS[0];
    }
    const colorIndex = CommonConstants.PRESET_COLORS.indexOf(this.note.cardColor);
    return ColorUtils.getColorByIndexLevel(colorIndex >= 0 ? colorIndex : 0, 'page');
  }

  // ==================== 分享功能（系统分享面板逐张分享） ====================

  /**
   * 计算分享页面分页
   * 根据内容长度和屏幕尺寸计算需要几张图片才能完整分享
   * @returns 每页的分享信息列表
   */
  private calculateSharePages(): SharePageInfo[] {
    const note: Memo | null = this.note
    if (!note) {
      return []
    }

    const contentFontSize: number = 48
    const contentLineHeight: number = 64
    const sidePadding: number = 48
    const usableWidth: number = 1080 - sidePadding * 2
    const charsPerLine: number = Math.floor(usableWidth / contentFontSize)
    const summaryFontSize: number = 48
    const summaryLineHeight: number = 64
    const summaryCharsPerLine: number = Math.floor(usableWidth / summaryFontSize)
    const summaryLines: number = Math.ceil(note.summary.length / summaryCharsPerLine)
    const summaryHeight: number = summaryLines * summaryLineHeight
    const titleArea: number = 48 + 86 + 24
    const summaryLabelArea: number = 52 + 8
    const mdDividerArea: number = 16 + 2 + 16
    const contentLabelGap: number = 52 + 8
    const brandArea: number = 20 + 48
    const timeArea: number = 33 + 8 + 33 + 32
    const page1ContentHeight: number =
      1920 - titleArea - summaryLabelArea - summaryHeight - mdDividerArea - contentLabelGap - brandArea
    const page1Lines: number = Math.floor(page1ContentHeight / contentLineHeight)
    const page1Chars: number = page1Lines * charsPerLine
    const pageNContentHeight: number = 1920 - sidePadding - 86 - 20 - brandArea
    const pageNLines: number = Math.floor(pageNContentHeight / contentLineHeight)
    const pageNChars: number = pageNLines * charsPerLine
    const pageLastContentHeight: number = 1920 - sidePadding - 86 - 20 - timeArea - brandArea
    const pageLastLines: number = Math.floor(pageLastContentHeight / contentLineHeight)
    const pageLastChars: number = pageLastLines * charsPerLine
    const pages: SharePageInfo[] = []
    let remaining: string = note.content
    if (remaining.length <= page1Chars) {
      pages.push({
        showSummary: true,
        showTime: true,
        content: remaining,
        maxLines: page1Lines
      })
      return pages
    }
    pages.push({
      showSummary: true,
      showTime: false,
      content: remaining.substring(0, page1Chars),
      maxLines: page1Lines
    })
    remaining = remaining.substring(page1Chars)
    while (remaining.length > pageLastChars) {
      pages.push({
        showSummary: false,
        showTime: false,
        content: remaining.substring(0, pageNChars),
        maxLines: pageNLines
      })
      remaining = remaining.substring(pageNChars)
    }
    const lastLines: number = Math.min(pageLastLines, Math.ceil(remaining.length / charsPerLine))
    pages.push({
      showSummary: false,
      showTime: true,
      content: remaining,
      maxLines: lastLines
    })
    return pages
  }

  /**
   * 延迟函数
   * @param ms 延迟毫秒数
   * @returns Promise
   */
  private delay(ms: number): Promise<void> {
    return new Promise((resolve: () => void) => setTimeout(resolve, ms))
  }

  /**
   * @throws
   */
  private async pixelMapToBuffer(pixelMap: image.PixelMap): Promise<ArrayBuffer> {
    const packer: image.ImagePacker = image.createImagePacker()
    try {
      const packOpts: image.PackingOption = { format: 'image/jpeg', quality: 95 }
      const buffer: ArrayBuffer = await packer.packToData(pixelMap, packOpts)
      return buffer
    } finally {
      packer.release()
    }
  }

  /**
   * 将 Buffer 保存到临时文件
   * @param context 应用上下文
   * @param buffer 图片二进制数据
   * @returns 临时文件路径
   */
  private async saveBufferToTempFile(context: common.Context, buffer: ArrayBuffer): Promise<string> {
    const cacheDir: string = context.cacheDir
    hilog.info(DOMAIN, TAG, 'saveBufferToTempFile: cacheDir=' + cacheDir)
    const fileName: string = `MindGlowDiary_${Date.now()}.jpg`
    const filePath: string = cacheDir + '/' + fileName
    hilog.info(DOMAIN, TAG, 'saveBufferToTempFile: filePath=' + filePath)
    try {
      const stream: fs.Stream = await fs.createStream(filePath, 'w+')
      try {
        await stream.write(buffer)
      } finally {
        await stream.close()
      }
      hilog.info(DOMAIN, TAG, 'saveBufferToTempFile: write OK, size=' + buffer.byteLength)
    } catch (writeErr) {
      hilog.error(DOMAIN, TAG, 'saveBufferToTempFile: write failed, error=' + JSON.stringify(writeErr))
      throw new Error(JSON.stringify(writeErr))
    }
    hilog.info(DOMAIN, TAG, 'saveBufferToTempFile: returning path=' + filePath)
    return filePath
  }

  /**
   * 清理临时文件
   * @param filePath 临时文件路径
   */
  private cleanupTempFile(filePath: string): void {
    try {
      fs.unlinkSync(filePath)
    } catch (_e) {
      hilog.error(DOMAIN, TAG, 'cleanupTempFile failed')
    }
  }

  /**
   * 保存笔记图片到系统图库
   * 将笔记内容分页渲染为图片，逐张保存到系统相册
   */
  private async saveToGallery(): Promise<void> {
    if (!this.note) {
      return
    }
    hilog.info(DOMAIN, TAG, 'saveToGallery started')
    this.showMenu = false
    this.isShareLoading = true
    const tempFiles: string[] = []
    try {
      const pages = this.calculateSharePages()
      const totalPages = pages.length
      hilog.info(DOMAIN, TAG, 'saveToGallery: totalPages=' + totalPages)
      if (pages.length === 0) {
        safeShowToast('没有可保存的内容')
        this.isShareLoading = false
        return
      }
      const context = this.context || getContext(this) as common.Context

      const createTimeText = this.formatDate(this.note.createTime)
      const updateTimeText = this.formatDate(this.note.updateTime)

      const colorIndex = CommonConstants.PRESET_COLORS.indexOf(this.note.cardColor)
      this.shareCardBgColor = colorIndex >= 0 ? CommonConstants.PAGE_BG_COLORS[colorIndex] : this.note.cardColor

      const srcFileUris: string[] = []
      const photoCreationConfigs: photoAccessHelper.PhotoCreationConfig[] = []

      for (let i = 0; i < pages.length; i++) {
        hilog.info(DOMAIN, TAG, 'saveToGallery: processing page ' + (i + 1) + '/' + pages.length)
        const page = pages[i]
        this.shareCardTitle = this.note.title
        this.shareCardSummary = this.note.summary
        this.shareCardContent = page.content
        this.shareCardCreateTime = createTimeText
        this.shareCardUpdateTime = updateTimeText
        this.shareCardShowSummary = page.showSummary
        this.shareCardShowTime = page.showTime
        this.shareCardMaxLines = page.maxLines
        await this.delay(150)
        const pixelMap = await componentSnapshot.get('share_card')
        if (!pixelMap) {
          hilog.error(DOMAIN, TAG, 'saveToGallery: snapshot failed for page ' + (i + 1))
          continue
        }
        const buffer = await this.pixelMapToBuffer(pixelMap)
        const tempFilePath = await this.saveBufferToTempFile(context, buffer)
        hilog.info(DOMAIN, TAG, 'saveToGallery: tempFile=' + tempFilePath)
        const srcUri = fileUri.getUriFromPath(tempFilePath)
        hilog.info(DOMAIN, TAG, 'saveToGallery: srcUri=' + srcUri)
        srcFileUris.push(srcUri)
        tempFiles.push(tempFilePath)
        photoCreationConfigs.push({
          title: 'MindGlowDiary_' + (i + 1),
          fileNameExtension: 'jpg',
          photoType: photoAccessHelper.PhotoType.IMAGE,
          subtype: photoAccessHelper.PhotoSubtype.DEFAULT,
        })
      }

      if (srcFileUris.length === 0) {
        hilog.error(DOMAIN, TAG, 'saveToGallery: no images generated')
        safeShowToast('截图生成失败')
        this.isShareLoading = false
        return
      }

      this.isShareLoading = false
      hilog.info(DOMAIN, TAG, 'saveToGallery: calling showAssetsCreationDialog with ' + srcFileUris.length + ' images')

      const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context)
      const desFileUris: string[] = await phAccessHelper.showAssetsCreationDialog(
        srcFileUris,
        photoCreationConfigs
      )
      hilog.info(DOMAIN, TAG, 'saveToGallery: showAssetsCreationDialog returned ' + desFileUris.length + ' URIs')

      for (let i = 0; i < desFileUris.length; i++) {
        const desUri = desFileUris[i]
        const srcUri = srcFileUris[i]
        hilog.info(DOMAIN, TAG, 'saveToGallery: copying ' + srcUri + ' -> ' + desUri)
        try {
          const desFile = fs.openSync(desUri, fs.OpenMode.WRITE_ONLY)
          const srcFile = fs.openSync(srcUri, fs.OpenMode.READ_ONLY)
          fs.copyFileSync(srcFile.fd, desFile.fd)
          fs.closeSync(srcFile)
          fs.closeSync(desFile)
          hilog.info(DOMAIN, TAG, 'saveToGallery: copyFile done for image ' + (i + 1))
        } catch (copyErr) {
          hilog.error(DOMAIN, TAG,
            'saveToGallery: copyFile failed for image ' + (i + 1) + ', error=' + JSON.stringify(copyErr))
        }
      }

      safeShowToast(`已保存 ${desFileUris.length} 张图片到图库`)
      hilog.info(DOMAIN, TAG, 'saveToGallery: completed successfully')
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'saveToGallery catch error: ' + JSON.stringify(error))
      safeShowToast('保存失败')
    } finally {
      hilog.info(DOMAIN, TAG, 'saveToGallery: cleanup, removing ' + tempFiles.length + ' temp files')
      for (const filePath of tempFiles) {
        this.cleanupTempFile(filePath)
      }
      this.isShareLoading = false
      hilog.info(DOMAIN, TAG, 'saveToGallery finished')
    }
  }

  /**
   * 页面构建
   * 渲染页面 UI，根据状态展示：加载中 / 笔记内容 / 更多功能菜单 / 删除确认弹窗 / 分享加载中
   */
  build() {
    Column() {
      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40)
          Text('加载中...').fontSize(14).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 8 })
        }
        .width('100%').flexGrow(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else if (this.note) {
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
            .onClick(() => this.handleBack())

            Button() {
              Text('\u22EF')
                .fontSize(22)
                .fontColor(CommonConstants.TEXT_COLOR_WHITE)
            }
            .width(36)
            .height(36)
            .backgroundColor('rgba(255, 255, 255, 0.2)')
            .borderRadius(18)
            .onClick(() => this.showMenu = true)
          }
          .width('100%')
          .padding({
            left: 16,
            right: 16,
            top: 5,
            bottom: 5
          })
          .justifyContent(FlexAlign.SpaceBetween)
          .alignItems(VerticalAlign.Center)
          .backgroundColor(CommonConstants.THEME_COLOR)

          Column() {
            Scroll() {
              Column({ space: 20 }) {
                Text(this.note.title)
                  .fontSize(24)
                  .fontWeight('Bold')
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .width('100%')
                  .textAlign(TextAlign.Start)
                Text(this.note.content)
                  .fontSize(16)
                  .fontColor(CommonConstants.TEXT_COLOR)
                  .width('100%')
                  .textAlign(TextAlign.Start)
                  .lineHeight(24)
                Column() {
                  Text(`创建于 ${DateUtils.formatToChinese(this.note.createTime)}`)
                    .fontSize(12).fontColor(CommonConstants.TEXT_COLOR_SECONDARY)
                  Text(`编辑于 ${DateUtils.formatToChinese(this.note.updateTime)}`)
                    .fontSize(12).fontColor(CommonConstants.TEXT_COLOR_SECONDARY).margin({ top: 4 })
                }
                .width('100%')
                .alignItems(HorizontalAlign.End)
                .margin({ top: 40, bottom: 25 })
              }
              .width('100%')
              .padding(6)
              .backgroundColor('transparent')
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            .flexGrow(1)
            .padding({
              top: 8,
              left: 12,
              right: 12,
              bottom: 48 + safeAreaBottomValue
            })
            .scrollBar(BarState.Auto)
          }
          .width('100%')
          .flexGrow(1)
          .backgroundColor('transparent')
        }
        .width('100%').height('100%').backgroundColor(this.getPageBgColor())
      }

      if (this.showMenu) {
        Column() {
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .position({ x: 0, y: 0 })
        .zIndex(9)
        .onClick(() => {
          this.showMenu = false;
        })

        Column() {
          Text('更多功能').fontSize(18).fontWeight('Bold').fontColor(CommonConstants.TEXT_COLOR).margin({ bottom: 16 });

          Row() {
            SymbolGlyph($r('sys.symbol.square_and_pencil'))
              .fontSize(20)
              .margin({ left: 20, right: 5 })
            Text('编辑').fontSize(16).fontColor(CommonConstants.TEXT_COLOR)
          }
          .width('100%')
          .backgroundColor(CommonConstants.CANCEL_BG)
          .borderRadius(20)
          .padding(10)
          .margin({ bottom: 10 })
          .onClick(() => {
            this.handleEdit();
          })

          Row() {
            SymbolGlyph($r('sys.symbol.share'))
              .fontSize(20)
              .margin({ left: 20, right: 5 })
            Text('保存到图库').fontSize(16).fontColor(CommonConstants.TEXT_COLOR)
          }
          .width('100%')
          .padding(10)
          .backgroundColor(CommonConstants.CANCEL_BG)
          .borderRadius(20)
          .margin({ bottom: 10 })
          .onClick(() => {
            this.saveToGallery();
          })

          Row() {
            SymbolGlyph($r('sys.symbol.trash'))
              .fontSize(20)
              .margin({ left: 20, right: 5 })
            Text('删除').fontSize(16).fontColor(CommonConstants.DANGER_COLOR)
          }
          .width('100%')
          .padding(10)
          .backgroundColor(CommonConstants.CANCEL_BG)
          .borderRadius(20)
          .margin({ bottom: 10 })
          .onClick(() => {
            this.handleDelete();
          })

          Button() {
            Text('取消').fontSize(18).fontColor(CommonConstants.THEME_COLOR)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
          .borderRadius(24)
          .margin({ top: 10 })
          .onClick(() => {
            this.showMenu = false;
          })
        }
        .width('100%')
        .padding({
          top: 16,
          left: 16,
          right: 16,
          bottom: 32
        })
        .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
        .borderRadius({ topLeft: 16, topRight: 16 })
        .position({ bottom: 0 })
        .zIndex(10)
      }

      if (this.showDeleteConfirm) {
        ConfirmDialog({
          visible: this.showDeleteConfirm,
          title: '确认删除',
          message: '确定要删除这条笔记吗？\n删除后将无法恢复！',
          confirmText: '删除',
          onCancel: () => {
            this.cancelDelete();
          },
          onConfirm: () => {
            this.confirmDelete();
          }
        })
      }

      if (this.isShareLoading) {
        Stack() {
          if (this.shareCardContent !== '') {
            ShareImageCardComponent({
              title: this.shareCardTitle,
              summary: this.shareCardSummary,
              content: this.shareCardContent,
              createTimeText: this.shareCardCreateTime,
              updateTimeText: this.shareCardUpdateTime,
              cardColor: this.shareCardBgColor,
              showSummary: this.shareCardShowSummary,
              showTime: this.shareCardShowTime,
              maxLines: this.shareCardMaxLines
            })
              .id('share_card').width(1080).height(1920)
          }
          Column() {
          }.width('100%').height('100%').backgroundColor('rgba(0, 0, 0, 0.5)')

          Column() {
            LoadingProgress().width(40).height(40)
            Text('处理中...').fontSize(16).fontColor(CommonConstants.TEXT_COLOR).margin({ top: 12 })
          }
          .width(200)
          .height(120)
          .padding(24)
          .backgroundColor(CommonConstants.TEXT_COLOR_WHITE)
          .borderRadius(12)
        }
        .width('100%').height('100%').position({ x: 0, y: 0 }).zIndex(15)
      }
    }
    .padding({ top: safeAreaTopValue })
    .width('100%').height('100%').backgroundColor(CommonConstants.BACKGROUND_COLOR)
  }
}
