////////////////////////////////////////////////////////////////////////////////
// build_objc.sh —— theos 交叉编译 iOS 版的构建脚本
// 可在 Linux / macOS / Termux 上运行（需要 THEOS 已配置好 iOS SDK）
////////////////////////////////////////////////////////////////////////////////
#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
ROOT="$(pwd)"
SRC="$ROOT/Sources"
OUT="$ROOT/out"
APP="$OUT/GameTool.app"

# ---------- 1. 检查 theos ----------
if [ -z "${THEOS:-}" ]; then
  if [ -d "$HOME/theos" ]; then
    export THEOS="$HOME/theos"
  elif [ -d "/opt/theos" ]; then
    export THEOS="/opt/theos"
  else
    echo "❌ 没找到 THEOS。先跑 setup_theos.sh"
    exit 1
  fi
fi

SDK="${IOS_SDK_PATH:-$THEOS/sdks/iPhoneOS15.6.sdk}"
if [ ! -d "$SDK" ]; then
  SDK="$(ls -d "$THEOS"/sdks/iPhoneOS*.sdk 2>/dev/null | head -1 || true)"
fi
if [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
  echo "❌ 没有 iOS SDK，检查 $THEOS/sdks/"
  exit 1
fi
echo "==> THEOS : $THEOS"
echo "==> SDK   : $SDK"

CC="${THEOS}/toolchain/linux/iphone/bin/clang"
[ -x "$CC" ] || CC="$(command -v clang)"

# ---------- 2. 清理 ----------
rm -rf "$OUT"
mkdir -p "$APP"

# ---------- 3. 编译 ----------
ARCH_FLAGS="-arch arm64 -arch arm64e -miphoneos-version-min=14.0"

"$CC" -isysroot "$SDK" $ARCH_FLAGS \
  -fobjc-arc -O2 -fembed-bitcode-marker \
  -I "$SRC" \
  -framework UIKit -framework Foundation -framework CoreGraphics \
  -framework QuartzCore -framework ImageIO \
  -lz \
  -o "$APP/GameTool" \
  "$SRC"/*.m

echo "==> 编译完成"

# ---------- 4. 打包资源 ----------
cp "$ROOT/Info.plist" "$APP/Info.plist" 2>/dev/null || cp "$ROOT/../Info.plist" "$APP/Info.plist"
mkdir -p "$APP/Presets"
cp "$ROOT/../Presets"/*.imazingapp "$APP/Presets/" 2>/dev/null || {
  echo "⚠️  没找到预设包，检查 ../Presets/"
}
printf 'APPL????' > "$APP/PkgInfo"

# ---------- 5. 签名（ldid 伪签名，TrollStore / 全能签 会重签）----------
if command -v ldid >/dev/null 2>&1; then
  ldid -S "$APP/GameTool"
  echo "==> ldid 伪签名完成"
else
  echo "⚠️  没装 ldid，跳过伪签名"
fi

# ---------- 6. 打 ipa ----------
mkdir -p "$OUT/Payload"
mv "$APP" "$OUT/Payload/"
( cd "$OUT" && zip -qr "$OUT/GameTool.ipa" Payload )

echo ""
echo "✅ 产物：$OUT/GameTool.ipa"
ls -lh "$OUT/GameTool.ipa"
