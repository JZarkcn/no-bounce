#!/usr/bin/env bash
# 构建 DockFocus.app（需要 macOS 13+ 与 Xcode Command Line Tools：xcode-select --install）
# 用法：scripts/build-app.sh [--install]   # --install 会复制到 /Applications
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
APP="$ROOT/build/DockFocus.app"

echo "==> swift build (release, universal)"
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/DockFocus"

echo "==> 组装 $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DockFocus"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

echo "==> ad-hoc 签名（本机使用；分发需 Developer ID + 公证）"
codesign --force --deep --sign - "$APP"
codesign --verify --verbose "$APP"

echo "==> 打包 zip 与 SHA-256"
(cd "$ROOT/build" && rm -f DockFocus.zip && ditto -c -k --keepParent DockFocus.app DockFocus.zip \
  && shasum -a 256 DockFocus.zip | tee DockFocus.zip.sha256)

if [[ "${1:-}" == "--install" ]]; then
  echo "==> 安装到 /Applications"
  pkill -x DockFocus 2>/dev/null || true
  rm -rf /Applications/DockFocus.app
  cp -R "$APP" /Applications/
  open /Applications/DockFocus.app
fi

echo "完成：$APP"
