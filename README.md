# GameTool 2.0 · 本地配置应用器（无卡密版）

## 这是什么

一个完全本地运行的 iOS App：内置 5 个 `.imazingapp` 配置包，选中即应用，
**没有卡密、没有授权验证、没有联网请求**。

原来是靠破解原版绕卡密，绕不过去（原版在 `canRequestApplication`
和 `performReplacement` 里各有一道独立闸门，且走服务端 Ed25519 回执）。
这个版本直接换思路：自己写一个，把预设包当资源。

## 目录

```
GameTool-clone/
├── project.yml              # xcodegen 工程描述
├── Sources/
│   ├── ContentView.swift    # 主页 + 包内容预览 + 文件导入
│   ├── PresetEngine.swift   # 扫包 / 解包 / 备份 / 原子写入 / 恢复 / 导出
│   ├── RemotePairing.swift  # 可选：配对文件走 AFC 拿真实游戏容器
│   └── Theme.swift          # 配色与按钮样式
└── Presets/                 # 5 个 .imazingapp（整目录打进 Bundle）
```

## 构建

```bash
brew install xcodegen
cd GameTool-clone
xcodegen generate
open GameTool.xcodeproj
# Xcode: 选 Team → 真机 → Run
```

不需要任何签名证书也能跑（免费 Apple ID 即可，7 天有效）。

## Bundle 里的 5 个包

| 包名 | 界面显示 | 内容 |
|---|---|---|
| 单广角 | 单广角 / 单广角不带画质 | 54 个文件，含 Active.sav 存档 |
| 单广角+200亮度 | 广角全画质默认流畅 | Active.sav + Cached.sav |
| 渲染优化-2k-流畅120鲜艳抗开=广角200 | 全画质120 + 200亮度 + 渲染优化 | UserCustom.ini(10791B) + 2 sav |
| 和平高清120 | 高清120 + 200亮度 | UserCustom.ini(10664B) + 2 sav |
| 高清120 | 三角洲行动(dfm)配置 | com.tencent.tmgp.dfm.plist |

## 应用逻辑

1. `scanBundledPresets()` 扫 Bundle 里的 `Presets/`，读 ZIP central directory 数文件数
2. 点「立即应用」→ `Archive.unzip` 解到临时目录
3. `backupOriginal` 先把游戏容器里的原文件备份到 `.gametool-original-backups/`，写 `original-backup-manifest.plist`
4. 逐个文件 `copy → .gametool-replacement-xxx → move`（原子替换，失败可回滚）
5. 跳过 `.beacon`、`.lock`、`Payload/` 等系统杂项
6. 「恢复原始配置」按清单写回，原本不存在的文件删掉

## 写到哪里

有配对文件 → `RemotePairing.resolveContainer` 走 AFC 拿真实游戏容器；
没有 → 落到 App 沙盒 `Documents/SharedContainer/<bundleID>/`，只做文件导出不碰游戏。

## 额外功能

- 每个包右侧的列表图标：看包内所有文件和大小
- 底部「导出这个 .imazingapp 到文件」：复制到 `文件 → 我的 iPhone → GameTool`
- 「从文件选择配置文件」：导入外部 `.imazingapp` 应用
