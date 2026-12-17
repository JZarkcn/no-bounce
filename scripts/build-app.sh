#!/usr/bin/env bash
# 用 Xcode 构建 "No Bounce.app"（Release，Apple 芯片 + Intel 通用）。
# 签名：工程里是作者的免费 Apple 开发者账号（Personal Team C26A4799Y3）。
#   别人构建：TEAM=<你的团队 ID> scripts/build-app.sh；没有账号就 TEAM=- 改成本机 ad-hoc 签名。
#   正式发布：DEVID=1 TEAM=<付费团队 ID> scripts/build-app.sh，用 "Developer ID Application" 证书签名（带时间戳），
#   再用 NOTARY_PROFILE=<名字> scripts/build-dmg.sh 提交公证。
# 用法：scripts/build-app.sh [--install]   # --install 会复制到 /Applications 并打开
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
APP_NAME="No Bounce.app"
APP="$ROOT/build/$APP_NAME"
DERIVED="$ROOT/build/xcode"

echo "==> 检查多语言表"
python3 scripts/localize.py --check | grep -v '^note:'

SIGN=()
if [[ -n "${DEVID:-}" ]]; then
  [[ -n "${TEAM:-}" && "${TEAM}" != "-" ]] || { echo "DEVID=1 需要 TEAM=<付费团队 ID>" >&2; exit 1; }
  SIGN=(CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=Developer ID Application" DEVELOPMENT_TEAM="$TEAM"
        PROVISIONING_PROFILE_SPECIFIER= "OTHER_CODE_SIGN_FLAGS=--timestamp")
elif [[ "${TEAM:-}" == "-" ]]; then
  SIGN=(CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=)
elif [[ -n "${TEAM:-}" ]]; then
  SIGN=(DEVELOPMENT_TEAM="$TEAM")
fi

echo "==> xcodebuild (Release, universal)"
xcodebuild -project NoBounce.xcodeproj -scheme NoBounce -configuration Release \
  -derivedDataPath "$DERIVED" -destination 'generic/platform=macOS' \
  -allowProvisioningUpdates ${SIGN[@]+"${SIGN[@]}"} build 2>&1 \
  | grep -E '^(\*\*|error|warning: [^M])' || true
BUILT="$DERIVED/Build/Products/Release/$APP_NAME"
[[ -d "$BUILT" ]] || { echo "构建失败，去掉 grep 重新运行看完整输出" >&2; exit 1; }

rm -rf "$APP"
ditto "$BUILT" "$APP"
# 可选：中文用户的收款码（微信 / 支付宝），放了才会打包（加文件会破坏签名，所以加完重签）
if [[ -f "$ROOT/Resources/tip-qr.png" ]]; then
  cp "$ROOT/Resources/tip-qr.png" "$APP/Contents/Resources/tip-qr.png"
  codesign --force --options runtime --timestamp --sign "$(codesign -dvv "$BUILT" 2>&1 | sed -n 's/^Authority=//p' | head -1)" "$APP"
fi

echo "==> 签名检查"
codesign --verify --strict --verbose=2 "$APP"
codesign -dv "$APP" 2>&1 | grep -E '^(Identifier|TeamIdentifier|Authority)=' | head -3
lipo -archs "$APP/Contents/MacOS/NoBounce"

echo "==> 打包 zip 与 SHA-256"
(cd "$ROOT/build" && rm -f NoBounce.zip && ditto -c -k --keepParent "$APP_NAME" NoBounce.zip \
  && shasum -a 256 NoBounce.zip | tee NoBounce.zip.sha256)

if [[ "${1:-}" == "--install" ]]; then
  echo "==> 安装到 /Applications"
  pkill -x NoBounce 2>/dev/null || true
  pkill -x StillDock 2>/dev/null || true   # 旧名
  pkill -x DockFocus 2>/dev/null || true   # 旧名
  sleep 1
  rm -rf "/Applications/$APP_NAME"
  ditto "$APP" "/Applications/$APP_NAME"
  open "/Applications/$APP_NAME"
fi

echo "完成：$APP"
