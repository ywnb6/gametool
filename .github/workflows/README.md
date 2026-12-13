# GitHub Actions 自动编译

## 步骤

1. 新建一个 GitHub 仓库（私有即可，免费额度够）
2. 把 `GameTool-clone/` 整个目录内容推到仓库根（含 `.github/`）
3. 打开仓库 → Actions 标签 → 选 "Build IPA" → Run workflow
4. 等 3~6 分钟，跑到绿色勾
5. 点这次运行 → 页面底部 Artifacts → 下载 `GameTool-ipa.zip`
6. 解压得到 `GameTool.ipa`

## 注意

- 用的是 `macos-14` runner（Apple Silicon + Xcode 15.4），公开仓库免费，私有仓库每月 2000 分钟够用几千次
- 产物**未签名**，装的时候用全能签 / TrollStore / Sideloadly 自签
- 这不是越狱工具，只是编译自己的 App，不依赖任何特权

## 推仓库命令

```bash
cd GameTool-clone
git init
git add .
git commit -m "GameTool 2.0"
git branch -M main
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```
