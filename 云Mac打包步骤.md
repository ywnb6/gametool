# 用云 Mac 打包 GameTool（10 分钟，约 1 元）

## 为什么是这个方案

工程是 SwiftUI 写的，只能用 macOS 上的 Xcode 编译。
你手上没有 Mac、GitHub 免费账号拿不到 macOS runner，
所以**按小时租一台真 Mac**是最快的路：0.8 元/小时，编完立刻销毁。

代码已经在你自己的 GitHub 上：
https://github.com/ywnb6/gametool

---

## 第一步：注册 Scaleway

1. 打开 https://console.scaleway.com/register
2. 邮箱注册，绑一张银行卡（Visa/Mastercard，国内卡可以）
3. 新账号一般有赠送额度，够用

> 不想绑卡的话看文末「备选平台」。

---

## 第二步：创建 Mac 实例

控制台左上角 **Products → Compute → Apple Silicon**

点 **Create an Apple Silicon Instance**

| 选项 | 选这个 |
|---|---|
| Zone | `fr-par-1`（巴黎，最便宜） |
| Instance type | **M1-M**（2 vCPU / 8 GB） |
| Operating System | **macOS 14 Sonoma** |
| Name | `gametool` |
| Billing | 按秒计费，不用管 |

点 **Create instance**，等 2~3 分钟状态变 `running`。

---

## 第三步：拿连接信息

实例详情页会显示：

```
Public IP:    51.xxx.xxx.xxx
Username:     root
Password:     xxxxxxxx
```

把这**三个东西**复制下来发我，或者自己往下走。

---

## 第四步：连上去跑打包脚本

### 方式 A：把信息发我，我远程跑

我这边用 ssh 直接连过去，装 Xcode Command Line Tools、跑 `build.sh`、
把产出的 `GameTool.ipa` 下载回来放到你的下载目录，全程你不用操作。

### 方式 B：你自己在终端跑

Mac 或 Linux 终端都行：

```bash
ssh root@51.xxx.xxx.xxx
# 输入密码

# 1. 装命令行工具（约 3 分钟）
xcode-select --install
# 弹出窗口点 Install，等它装完

# 2. 拉代码
git clone https://github.com/ywnb6/gametool.git
cd gametool

# 3. 一键打包
bash build-scripts/build.sh
# 产出 ./GameTool.ipa
```

打包脚本会自动：
- 检测缺 xcodegen 就 `brew install xcodegen`
- `xcodegen generate` 生成 .xcodeproj
- `xcodebuild -sdk iphoneos CODE_SIGNING_ALLOWED=NO` 编译
- 打 `Payload/` 压成 `GameTool.ipa`

### 下载 ipa

```bash
# 在你自己的电脑上
scp root@51.xxx.xxx.xxx:/root/gametool/GameTool.ipa ./
```

---

## 第五步：销毁实例（停止计费）

Scaleway 控制台 → 实例 → 右上角 **Delete** → 确认。
按秒计费，用了 12 分钟大约 €0.02 ≈ **0.15 元**。

---

## 装在手机上

`GameTool.ipa` 是**未签名包**，三种装法：

| 工具 | 操作 |
|---|---|
| 全能签 | ipa 拖进去 → 选证书 → 签名 → 安装 |
| TrollStore | 文件 App 点 ipa → 分享 → TrollStore |
| Sideloadly | 电脑插线 → 拖 ipa → 填 Apple ID → Start |

Bundle ID 是 `com.dsh.gametool`，随便改都不影响（这版不靠系统特权）。

---

## 备选平台

| 平台 | 价格 | 特点 |
|---|---|---|
| **Scaleway** | €0.10/小时 | 最便宜，SSH 可用，推荐 |
| **MacinCloud** | $1/小时 | 浏览器远程桌面，不用会命令行 |
| **MacStadium** | $0.20/小时起 | 企业级，也要绑卡 |
| **AWS EC2 mac1.metal** | $0.65/小时，最少 24h | 不划算 |

---

## 常见问题

**Q: 绑卡有风险吗？**
按量付费，用完删除实例就不再产生费用。建议装完立刻删。

**Q: 需要自己装 Xcode 吗？**
不需要。脚本用的是 Command Line Tools（`xcode-select --install`，约 3 分钟），
只要 `iphoneos` SDK，不要完整的 Xcode GUI。

**Q: 编译会失败吗？**
`CODE_SIGNING_ALLOWED=NO` 已经关掉签名，只做编译。
如果报 `xcodegen: command not found`，脚本会先 `brew install`。
真出错了把日志贴我。

**Q: 能不能不要钱？**
可以，但要我把 SwiftUI 改写成 ObjC + UIKit 才能在 Linux runner 上编，
界面还原度会下降，工作量也大。租 Scaleway 0.15 元更省事。
