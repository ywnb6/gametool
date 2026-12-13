#!/usr/bin/env bash
# 
# build_objc.sh —— theos 交叉编译 iOS 版的构建脚本
# 可在 Linux / macOS / Termux 上运行（需要 THEOS 已配置好 iOS SDK）
# 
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

# 找 theos 的交叉 clang（不同版本路径不同）
CC=""
for c in \
  "$THEOS/toolchain/linux/iphone/bin/clang" \
  "$THEOS/toolchain/linux/iphone/bin/arm64-apple-darwin-clang" \
  "$THEOS/toolchain/Linux/iphone/bin/clang" \
  "/opt/theos/toolchain/linux/iphone/bin/clang"; do
  if [ -x "$c" ]; then CC="$c"; break; fi
done

# 没有 theos 私有工具链时，用系统 clang + --target
if [ -z "$CC" ]; then
  CC="$(command -v clang)"
  TARGET_FLAGS="--target=arm64-apple-ios14.0 -arch arm64"
else
  TARGET_FLAGS="-arch arm64 -arch arm64e -miphoneos-version-min=14.0"
fi
echo "==> CC    : $CC"

# ---------- 2. 清理 ----------
rm -rf "$OUT"
mkdir -p "$APP"

# ---------- 3. 编译 ----------


# Linux 上用系统 clang 时要指定 lld 和 Mach-O 目标
EXTRA_LD=""
if ! "$CC" --version 2>/dev/null | grep -qi apple; then
  EXTRA_LD="-fuse-ld=lld -Wl,-platform_version,ios,14.0,15.6"

  # __isPlatformVersionAtLeast / libarclite 需要 clang 自带的 iOS 运行库
  RT="$(dirname "$($CC -print-prog-name=ld.lld 2>/dev/null)")"
  for d in \
    "$RT/../lib/clang"/*/lib/darwin \
    /usr/lib/clang/*/lib/darwin \
    "$SDK/usr/lib"; do
    if [ -d "$d" ]; then
      EXTRA_LD="$EXTRA_LD -L$d"
    fi
  done
  # 显式拉 libclang_rt.ios.a（有就链）
  for rt in "$RT/../lib/clang"/*/lib/darwin/libclang_rt.ios.a \
            /usr/lib/clang/*/lib/darwin/libclang_rt.ios.a; do
    [ -f "$rt" ] && EXTRA_LD="$EXTRA_LD $rt"
  done
fi

"$CC" -isysroot "$SDK" $TARGET_FLAGS $EXTRA_LD \
  -fobjc-arc -O2 \
  -I "$SRC" \
  -F "$SDK/System/Library/Frameworks" \
  -L "$SDK/usr/lib" \
  -framework UIKit -framework Foundation -framework CoreGraphics \
  -framework QuartzCore -framework ImageIO \
  -lz \
  -Wl,-U,___isPlatformVersionAtLeast \
  -Wl,-undefined,dynamic_lookup \
  -o "$APP/GameTool" \
  "$SRC"/*.m \
  2>&1 || {
    echo "❌ 编译失败"
    exit 1
  }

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
