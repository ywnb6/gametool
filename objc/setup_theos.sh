////////////////////////////////////////////////////////////////////////////////
// setup_theos.sh —— 在 Linux/Ubuntu 上装 theos 交叉编译环境
// 一次装好，之后 build_objc.sh 就能直接编 iOS 版
////////////////////////////////////////////////////////////////////////////////
#!/usr/bin/env bash
set -euo pipefail

echo "==> 1/5 安装系统依赖"
sudo apt-get update -qq
sudo apt-get install -y -qq \
  git make clang lld libssl-dev libxml2-dev \
  libicu-dev pkg-config zlib1g-dev \
  ca-certificates curl unzip zip

echo "==> 2/5 克隆 theos"
if [ ! -d "$HOME/theos" ]; then
  git clone --recursive https://github.com/theos/theos.git "$HOME/theos"
else
  echo "    已存在，跳过"
fi

export THEOS="$HOME/theos"

echo "==> 3/5 下载 iOS SDK（iPhoneOS15.6）"
mkdir -p "$THEOS/sdks"
if [ ! -d "$THEOS/sdks/iPhoneOS15.6.sdk" ]; then
  cd "$THEOS/sdks"
  # theos 官方 SDK 源
  if curl -fL -o sdk.zip \
      "https://github.com/theos/sdks/releases/download/master/iPhoneOS15.6.sdk.zip"; then
    unzip -q sdk.zip && rm -f sdk.zip
    echo "    SDK 解压完成"
  else
    echo "    ⚠️  官方源下载失败，改用镜像"
    curl -fL -o sdk.zip \
      "https://ghproxy.net/https://github.com/theos/sdks/releases/download/master/iPhoneOS15.6.sdk.zip" \
      && unzip -q sdk.zip && rm -f sdk.zip
  fi
else
  echo "    已存在，跳过"
fi

echo "==> 4/5 安装 ldid（伪签名工具）"
if ! command -v ldid >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install ldid
  else
    cd /tmp
    git clone --depth 1 https://github.com/ProcursusTeam/ldid.git ldid-src 2>/dev/null || true
    if [ -d ldid-src ]; then
      cd ldid-src
      git submodule update --init --recursive 2>/dev/null || true
      make -j"$(nproc)" CXXFLAGS="-std=c++17" || true
      sudo cp ./ldid /usr/local/bin/ 2>/dev/null || cp ./ldid "$HOME/.local/bin/" 2>/dev/null || true
    fi
  fi
fi
command -v ldid >/dev/null 2>&1 && echo "    ldid OK" || echo "    ⚠️ ldid 未装上，不影响编译（TrollStore 会自动签）"

echo "==> 5/5 写环境变量"
SHELL_RC="$HOME/.bashrc"
if ! grep -q 'THEOS' "$SHELL_RC" 2>/dev/null; then
  {
    echo ''
    echo '# --- theos ---'
    echo "export THEOS=\"\$HOME/theos\""
    echo 'export PATH="$THEOS/bin:$PATH"'
  } >> "$SHELL_RC"
fi

echo ""
echo "✅ 环境就绪"
echo ""
echo "下一步："
echo "  export THEOS=\$HOME/theos"
echo "  cd $(dirname "$0") && bash build_objc.sh"
