#!/bin/bash
# 在 Mac 上一键编译并导出 GameTool.ipa
set -e
cd "$(dirname "$0")/.."

echo "==> 1/4 检查 xcodegen"
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "缺 xcodegen，正在安装（需要 Homebrew）…"
  if ! command -v brew >/dev/null 2>&1; then
    echo "缺 Homebrew，先装：/bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    exit 1
  fi
  brew install xcodegen
fi

echo "==> 2/4 生成工程"
xcodegen generate

echo "==> 3/4 编译（模拟器 API 但目标真机 arm64）"
xcodebuild -project GameTool.xcodeproj \
  -scheme GameTool \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath ./build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  clean build

APP=build/Build/Products/Release-iphoneos/GameTool.app
if [ ! -d "$APP" ]; then
  echo "编译产物没找到：$APP"
  exit 1
fi

echo "==> 4/4 打成 ipa"
rm -rf Payload GameTool.ipa
mkdir -p Payload
cp -R "$APP" Payload/
zip -qr GameTool.ipa Payload
rm -rf Payload

echo ""
echo "✅ 完成：$(pwd)/GameTool.ipa"
ls -lh GameTool.ipa
echo ""
echo "用全能签 / TrollStore / Sideloadly 直接装。"
