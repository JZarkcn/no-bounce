# dmgbuild 配置：由 scripts/build-dmg.sh 调用（dmgbuild -s scripts/dmg-settings.py -D app=... -D bg=...）
# 图标坐标须与 scripts/make-dmg-art.swift 中 Background 的 appPos / appsPos 一致。
import os

app = defines["app"]          # noqa: F821  dmgbuild 注入
background = defines["bg"]    # noqa: F821
icon = defines["icon"]        # noqa: F821  DMG 卷图标

files = [app]
symlinks = {"Applications": "/Applications"}

format = "UDZO"
filesystem = "HFS+"
size = None

window_rect = ((200, 120), (720, 320))
icon_size = 80
text_size = 13
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False

icon_locations = {
    os.path.basename(app): (200, 112),
    "Applications": (520, 112),
}
