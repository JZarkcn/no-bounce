#!/usr/bin/env bash
# 无 GUI 的等价命令行版本，用于验证机制或在脚本 / 快捷指令中调用。
# 用法：dockfocus.sh on|off|status
set -euo pipefail

status() {
  local v
  v="$(defaults read com.apple.dock no-bouncing 2>/dev/null || echo 0)"
  if [[ "$v" == "1" ]]; then echo "专注模式（no-bouncing=1）"; else echo "自由模式（no-bouncing 未设置或为 0）"; fi
}

case "${1:-status}" in
  on)  defaults write com.apple.dock no-bouncing -bool true;  killall Dock; status ;;
  off) defaults delete com.apple.dock no-bouncing 2>/dev/null || true; killall Dock; status ;;
  status) status ;;
  *) echo "用法：$0 on|off|status" >&2; exit 2 ;;
esac
