#!/usr/bin/env bash
# 构建 "No Bounce.app"（需要 macOS 13+ 与 Xcode Command Line Tools：xcode-select --install）
# 用法：scripts/build-app.sh [--install]   # --install 会复制到 /Applications
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
APP_NAME="No Bounce.app"
APP="$ROOT/build/$APP_NAME"

echo "==> swift build (release, universal)"
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/NoBounce"

echo "==> 组装 $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/NoBounce"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
# 可选：中文用户的收款码（微信 / 支付宝），放了才会打包
[[ -f "$ROOT/Resources/tip-qr.png" ]] && cp "$ROOT/Resources/tip-qr.png" "$APP/Contents/Resources/tip-qr.png"

echo "==> ad-hoc 签名（本机使用；分发需 Developer ID + 公证）"
codesign --force --deep --sign - "$APP"
codesign --verify --verbose "$APP"

echo "==> 打包 zip 与 SHA-256"
(cd "$ROOT/build" && rm -f NoBounce.zip && ditto -c -k --keepParent "$APP_NAME" NoBounce.zip \
  && shasum -a 256 NoBounce.zip | tee NoBounce.zip.sha256)

if [[ "${1:-}" == "--install" ]]; then
  echo "==> 安装到 /Applications"
  pkill -x NoBounce 2>/dev/null || true
  pkill -x StillDock 2>/dev/null || true   # 旧名
  pkill -x DockFocus 2>/dev/null || true   # 旧名
  rm -rf "/Applications/$APP_NAME"
  cp -R "$APP" /Applications/
  open "/Applications/$APP_NAME"
fi

echo "完成：$APP"
