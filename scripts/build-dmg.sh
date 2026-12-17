#!/usr/bin/env bash
# 打 DMG 安装包：带背景图的安装窗口（拖到“应用程序”，再打开）。发布版应先公证（见下方 NOTARY_PROFILE）。
# 先运行 scripts/build-app.sh。需要 dmgbuild：DMGBUILD=<dmgbuild 路径> 或 PATH 里有 dmgbuild
#   （python3 -m venv .venv-dmg && .venv-dmg/bin/pip install dmgbuild）。
# 用法：scripts/build-dmg.sh
# 公证（app 须是 Developer ID 签名，见 build-app.sh 的 DEVID=1）：
#   先由作者本人运行一次 xcrun notarytool store-credentials <名字> 存好 Apple ID 和 App 专用密码，
#   然后 NOTARY_PROFILE=<名字> scripts/build-dmg.sh：给 DMG 签名 → 提交公证并等待 → 把公证票据钉进 DMG。
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
APP="$ROOT/build/No Bounce.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
OUT="$ROOT/build/NoBounce-$VERSION.dmg"
WORK="$ROOT/build/dmg-work"
DMGBUILD="${DMGBUILD:-$(command -v dmgbuild || true)}"
[[ -n "$DMGBUILD" ]] || { echo "找不到 dmgbuild，见脚本开头说明" >&2; exit 1; }

rm -rf "$WORK" && mkdir -p "$WORK"

echo "==> 生成背景图与示意图"
swiftc -O scripts/make-dmg-art.swift -o "$WORK/make-dmg-art"
"$WORK/make-dmg-art" "$ROOT/Resources/dmg" >/dev/null

echo "==> 合成 Retina 背景（1x + 2x → tiff）"
tiffutil -cathidpicheck "$ROOT/Resources/dmg/background.png" "$ROOT/Resources/dmg/background@2x.png" \
  -out "$WORK/background.tiff" 2>/dev/null

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  # 先给 app 本身公证并钉票据：拖进“应用程序”后离线首次打开也能通过 Gatekeeper
  echo "==> 公证 app 本身"
  (cd "$WORK" && rm -f app.zip && ditto -c -k --keepParent "$APP" app.zip)
  xcrun notarytool submit "$WORK/app.zip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
fi

echo "==> 打包 $OUT"
rm -f "$OUT"
"$DMGBUILD" -s scripts/dmg-settings.py -D app="$APP" \
  -D bg="$WORK/background.tiff" -D icon="$ROOT/Resources/Bundle/AppIcon.icns" "No Bounce" "$OUT"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  ID="$(codesign -dvv "$APP" 2>&1 | sed -n 's/^Authority=//p' | head -1)"
  [[ "$ID" == "Developer ID Application:"* ]] || { echo "app 不是 Developer ID 签名（$ID），不能公证" >&2; exit 1; }
  echo "==> 给 DMG 签名"
  codesign --force --timestamp --sign "$ID" "$OUT"
  echo "==> 提交苹果公证（通常几分钟）"
  xcrun notarytool submit "$OUT" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "==> 钉上公证票据"
  xcrun stapler staple "$OUT"
  xcrun stapler validate "$OUT"
  spctl -a -vv -t open --context context:primary-signature "$OUT"
fi
shasum -a 256 "$OUT" | tee "$OUT.sha256"
echo "完成：$OUT"
