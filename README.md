# MindGlow Diary（心晴日记）

<p align="center">
  <b>⚠️ 本代码仅供学习 HarmonyOS 开发交流使用，严禁任何形式的商业用途或二次打包发布。</b>
</p>

## 📖 项目简介

**MindGlow Diary**（中文名：心晴日记）是一款专为个人设计的本地日记应用，旨在辅助记录和回顾心理学知识学习历程。

### 开发背景

从 **2025 年暑假**开始，我开始坚持每天学习一个心理学知识，渐渐养成习惯并长期坚持。为了更系统地记录学习心得、整理知识体系，我开发了这款应用，作为个人学习的辅助工具。

### 设计原则

- **纯本地运行**：所有数据仅存储在设备本地，不上传任何服务器
- **零登录**：无需账号注册或登录，打开即用
- **不上架**：不发布到应用商店，仅个人使用
- **隐私优先**：开发者无法访问任何用户数据

## ✨ 核心特性

| 特性 | 说明 |
|------|------|
| 📝 日记管理 | 创建、编辑、查看、删除日记，支持自定义日期 |
| 🗂️ 分类浏览 | 按年份/月份时间线浏览历史记录 |
| 🔍 全文搜索 | 支持关键词搜索，带搜索历史和结果高亮 |
| 📊 学习统计 | 总笔记数、本周新增、连续学习天数等统计数据 |
| 💬 名言管理 | 内置心理学相关名言，支持随机展示和管理 |
| 📤 导入导出 | JSON 格式数据备份与恢复，含冲突检测 |
| 🖼️ 分享功能 | 生成精美图片卡片，分享到社交平台 |
| 🎨 个性化 | 支持自定义笔记卡片颜色 |

## 📱 应用截图

> 注：以下截图使用测试数据，内容并非真实心理学知识，仅用于功能展示。

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/01-home.png" width="100%"><br>
      首页
    </td>
    <td align="center">
      <img src="docs/screenshots/02-edit-note.png" width="100%"><br>
      新建笔记
    </td>
    <td align="center">
      <img src="docs/screenshots/03-category.png" width="100%"><br>
      分类浏览
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/04-month-detail.png" width="100%"><br>
      月份详情
    </td>
    <td align="center">
      <img src="docs/screenshots/05-note-detail.png" width="100%"><br>
      笔记详情
    </td>
    <td align="center">
      <img src="docs/screenshots/06-quote-manage.png" width="100%"><br>
      名言管理
    </td>
  </tr>
</table>

## 🛠️ 技术栈

- **平台**：[HarmonyOS](https://www.harmonyos.com/) / OpenHarmony（ArkTS）
- **存储**：本地 SQLite 关系型数据库
- **架构**：五层分层（UI → Service → Store → DAO → 底座 model/utils/constants）
- **设备支持**：手机、平板、2in1 设备

## 📂 项目结构

```
entry/src/main/ets/
├── constants/              # 常量定义（路由参数、通用常量）
├── data/                   # 数据层
│   ├── database/           # DAO、数据库帮助类
│   ├── model/              # 数据模型定义（Memo、Quote、DTO）
│   └── SeedData.ets        # 预设种子数据
├── entryability/           # 应用入口 Ability
├── services/               # 业务服务层
│   ├── MemoService         # 笔记 CRUD + 首页聚合
│   ├── CategoryService     # 分类浏览 + 年月统计
│   ├── SearchService       # 搜索 + 历史管理
│   ├── QuoteService        # 名言管理
│   └── ExportImportService # 导入导出 + 冲突处理
├── store/                  # 全局状态管理（AppStore）
├── ui/                     # 界面层
│   ├── components/         # 可复用组件
│   └── pages/              # 页面（HomePage、EditPage 等）
└── utils/                  # 工具类（日期、颜色、文件、路由等）
```

## 🚀 快速开始

### 环境要求

- DevEco Studio（推荐版本：5.0+）
- HarmonyOS SDK（API 20+，`compatibleSdkVersion 6.0.0(20)` / `targetSdkVersion 6.0.1(21)`）

### 构建步骤

1. 克隆仓库到本地
2. 使用 DevEco Studio 打开项目
3. 等待依赖同步完成
4. 连接鸿蒙设备或启动模拟器
5. 点击运行按钮构建并安装应用

## 🔐 权限说明

应用需要以下权限以支持完整功能：

| 权限 | 用途 |
|------|------|
| `ohos.permission.WRITE_IMAGEVIDEO` | 保存分享图片到相册 |
| `ohos.permission.READ_IMAGEVIDEO` | 读取媒体文件 |

## ⚠️ 免责声明

- **本项目仅供学习交流使用，不可用于商业用途**
- 所有数据存储在设备本地，开发者无法访问用户数据
- 不保证数据安全，建议定期手动导出备份
- 不发布上架应用商店，仅个人使用
- 使用 AI 辅助开发完成

## 📄 许可证

本项目采用自定义非商用许可证，详情见 [LICENSE](LICENSE) 文件。

---

**MindGlow Diary** — 记录每一次心灵成长的瞬间 ✨
