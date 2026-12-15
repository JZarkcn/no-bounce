#!/usr/bin/env bash
# 打 DMG 安装包：带背景图的安装窗口（拖到“应用程序” + 首次打开放行步骤）+ 中英日安装指南（Install Guide 安装指南.html）。
# 先运行 scripts/build-app.sh。需要 dmgbuild：DMGBUILD=<dmgbuild 路径> 或 PATH 里有 dmgbuild
#   （python3 -m venv .venv-dmg && .venv-dmg/bin/pip install dmgbuild）。
# 用法：scripts/build-dmg.sh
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

echo "==> 生成安装指南（图片内嵌）"
python3 -I - "$ROOT/Resources/dmg" "$WORK/guide.html" <<'PY'
import base64, sys, pathlib
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
html = (src / "guide.html").read_text("utf-8")
for key, name in (("{{BLOCKED_EN}}", "blocked-en.png"), ("{{SECURITY_EN}}", "security-en.png"),
                  ("{{BLOCKED_ZH}}", "blocked-zh.png"), ("{{SECURITY_ZH}}", "security-zh.png"),
                  ("{{BLOCKED_JA}}", "blocked-ja.png"), ("{{SECURITY_JA}}", "security-ja.png")):
    data = base64.b64encode((src / name).read_bytes()).decode()
    html = html.replace(key, "data:image/png;base64," + data)
assert "{{" not in html, "guide.html 里还有没替换的占位符"
out.write_text(html, "utf-8")
PY

echo "==> 打包 $OUT"
rm -f "$OUT"
"$DMGBUILD" -s scripts/dmg-settings.py -D app="$APP" -D guide="$WORK/guide.html" \
  -D bg="$WORK/background.tiff" -D icon="$ROOT/Resources/Bundle/AppIcon.icns" "No Bounce" "$OUT"
shasum -a 256 "$OUT" | tee "$OUT.sha256"
echo "完成：$OUT"
