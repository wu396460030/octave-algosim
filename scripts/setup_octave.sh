#!/usr/bin/env bash
# setup_octave.sh - macOS / Linux / Git-Bash 一键准备 GNU Octave 环境
#
# 用法:
#   bash setup_octave.sh --check     # 只检测, 不改系统 (默认)
#   bash setup_octave.sh --apply     # 检测 + 安装 (需用户明确同意)
#
# 设计原则与 Windows 版一致:
#   1) 默认只读, 绝不擅自安装
#   2) --apply 先打印将执行的命令再执行
#   3) 安装耗时长(~526MB), 若执行环境有超时, 用 --check 生成命令交给用户自己跑
#
# 合规: GNU Octave 为 GPLv3 开源软件, 本脚本只调用官方/镜像下载源,
#       不打包也不分发 Octave 二进制。

set -uo pipefail

MODE="check"
for arg in "$@"; do
  case "$arg" in
    --apply) MODE="apply" ;;
    --check) MODE="check" ;;
    -h|--help)
      echo "usage: bash setup_octave.sh [--check|--apply]"; exit 0 ;;
    *) echo "[WARN] unknown arg: $arg" ;;
  esac
done

TUNA="https://mirrors.tuna.tsinghua.edu.cn/gnu/octave/"
USTC="https://mirrors.ustc.edu.cn/gnu/octave/"
OFFICIAL="https://ftp.gnu.org/gnu/octave/"

echo "======== Octave environment check ========"

# ---- 检测 ----
# 关键: 很多用户装了 Octave 但没加 PATH(实测常见)。此时不必要求用户配 PATH,
#       直接扫出绝对路径交给 AI 调用即可。
find_octave() {
  # 1) PATH 里找
  if command -v octave-cli >/dev/null 2>&1; then { echo "PATH:$(command -v octave-cli)"; return 0; }; fi
  if command -v octave >/dev/null 2>&1;      then { echo "PATH:$(command -v octave)";      return 0; }; fi

  # 2) 已知安装位置(Windows Git Bash 路径风格, 含自定义盘符)
  local m d
  for m in "/c/Program Files/GNU Octave/Octave-"*/mingw64/bin/octave-cli.exe \
           "/c/Program Files (x86)/GNU Octave/Octave-"*/mingw64/bin/octave-cli.exe; do
    [ -x "$m" ] && { echo "SCAN:$m"; return 0; }
  done
  for d in c d e f; do
    for m in "/$d/opt/Octave/"*/mingw64/bin/octave-cli.exe \
             "/$d/Octave/"*/mingw64/bin/octave-cli.exe \
             "/$d/octave/"*/mingw64/bin/octave-cli.exe; do
      [ -x "$m" ] && { echo "SCAN:$m"; return 0; }
    done
  done

  # 3) macOS / Linux 常见位置
  for m in /Applications/Octave-*/Contents/Resources/usr/bin/octave-cli \
           /usr/local/bin/octave-cli /usr/bin/octave-cli \
           /opt/octave/*/bin/octave-cli /opt/local/bin/octave-cli; do
    [ -x "$m" ] && { echo "SCAN:$m"; return 0; }
  done
  return 1
}

FOUND="$(find_octave)"

if [ -n "$FOUND" ]; then
  HOW="${FOUND%%:*}"
  BIN="${FOUND#*:}"
  echo "[OK]   found via $HOW: $BIN"
  echo "[OK]   version: $("$BIN" --version 2>/dev/null | head -1)"
  if [ "$HOW" = "SCAN" ]; then
    echo ""
    echo "[TIP]  Octave 已安装但不在 PATH 中 — 无需配置, AI 直接用上面的绝对路径调用即可。"
    echo "       若想在自己终端里也能直接敲 octave-cli, 再加进 PATH(可选)。"
    echo "ABSPATH=$BIN"
  fi
  echo ""
  echo "RESULT: Octave already available."
  echo "NEXT  : run setup_env.m inside Octave for a full health check:"
  echo "        \"$BIN\" --eval \"setup_env()\""
  exit 0
fi

echo "[MISS] octave not found (neither in PATH nor in known install locations)"
echo ""

# ---- 识别平台与安装命令 ----
UNAME="$(uname -s)"
case "$UNAME" in
  Darwin)   OS="macos" ;;
  Linux)    OS="linux" ;;
  MINGW*|MSYS*|CYGWIN*) OS="gitbash-windows" ;;
  *)        OS="unknown" ;;
esac

echo "Platform: $OS"
echo "Plan:"

case "$OS" in
  macos)
    if command -v brew >/dev/null 2>&1; then
      PLAN="brew install octave"
    else
      PLAN="(Homebrew not found) install Homebrew first: https://brew.sh"
    fi
    ;;
  linux)
    if command -v apt-get >/dev/null 2>&1; then
      PLAN="sudo apt-get update && sudo apt-get install -y octave"
    elif command -v dnf >/dev/null 2>&1; then
      PLAN="sudo dnf install -y octave"
    elif command -v pacman >/dev/null 2>&1; then
      PLAN="sudo pacman -S --noconfirm octave"
    else
      PLAN="(no known package manager) download from $TUNA"
    fi
    ;;
  gitbash-windows)
    if command -v winget >/dev/null 2>&1; then
      PLAN="winget install --id GNU.Octave -e --accept-source-agreements --accept-package-agreements"
    else
      PLAN="(winget not found in Git Bash) use scripts/setup_octave.ps1 in PowerShell, or download from $TUNA"
    fi
    ;;
  *)
    PLAN="(unknown platform) download from $OFFICIAL"
    ;;
esac

echo "  $PLAN"
echo ""
echo "Mirrors (if download is slow): $TUNA"
echo "                               $USTC"
echo ""

if [ "$MODE" = "check" ]; then
  echo "RESULT: dry-run only, nothing changed."
  echo "TO APPLY (user runs in own terminal, or AI with --apply):"
  echo "  $PLAN"
  exit 1
fi

# ---- apply ----
echo ">>> Applying: $PLAN"
echo ">>> This may take 5-15 minutes (~526MB)."
echo ""
eval "$PLAN"
code=$?
echo ""
echo "exit code: $code"

if [ $code -ne 0 ]; then
  echo "[WARN] install failed. Download manually from: $TUNA"
  exit 2
fi

if command -v octave-cli >/dev/null 2>&1 || command -v octave >/dev/null 2>&1; then
  echo "RESULT: OK"
  exit 0
else
  echo "RESULT: installed but not on PATH. Open a NEW terminal."
  exit 3
fi
