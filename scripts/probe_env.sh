#!/bin/sh
# probe_env.sh - 纯 shell 环境探测（不依赖 Octave / MATLAB 本身）
#
# 为什么需要它:
#   env_probe.m 是 .m 脚本, 没有 Octave 时根本执行不了 —— 用 Octave 检测 Octave
#   是循环依赖。本脚本只用 POSIX shell + 文件系统, 在任何环境都能跑, 用来回答
#   唯一一个问题: 这台机器上有没有可用的 Octave 或 MATLAB, 绝对路径是什么。
#
# 用法:
#   sh probe_env.sh              # 人类可读报告
#   sh probe_env.sh --quiet      # 只输出 KEY=VALUE (供 AI 解析, 最常用)
#   sh probe_env.sh --json       # 输出 JSON
#
# 退出码: 0 = 找到可用运行时; 1 = 未找到
#
# 设计要点:
#   1) 先查 PATH, 再扫已知安装位置 —— 大量用户装了但没加 PATH, 只查 PATH 会误判
#   2) 输出 bash 风格与 Windows 风格两种路径, 避免调用方再转换
#   3) 不做任何安装动作, 只读

set -u

QUIET=0
JSON=0
for arg in "$@"; do
  case "$arg" in
    --quiet|-q) QUIET=1 ;;
    --json) JSON=1; QUIET=1 ;;
    --help|-h)
      sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
  esac
done

# ---------- 工具函数 ----------

# 把 bash 风格路径转成 Windows 风格(有 cygpath 才转; Linux/macOS 返回空)
to_win() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -w "$1" 2>/dev/null || echo ""
  else
    echo ""
  fi
}

# 取版本号(可能失败, 失败就给 unknown)
probe_version() {
  _v=$("$1" --version 2>/dev/null | head -1)
  if [ -z "$_v" ]; then echo "unknown"; else echo "$_v"; fi
}

KIND=""
ABSPATH=""
ON_PATH="no"

# ---------- 1. 先查 PATH ----------

if command -v octave-cli >/dev/null 2>&1; then
  KIND="octave"; ABSPATH=$(command -v octave-cli); ON_PATH="yes"
elif command -v octave >/dev/null 2>&1; then
  KIND="octave"; ABSPATH=$(command -v octave); ON_PATH="yes"
elif command -v matlab >/dev/null 2>&1; then
  KIND="matlab"; ABSPATH=$(command -v matlab); ON_PATH="yes"
fi

# ---------- 2. PATH 没找到, 扫已知安装位置 ----------

if [ -z "$ABSPATH" ]; then
  # 2.1 Windows: 各盘符下的常见安装根目录
  if [ "$(uname -s 2>/dev/null)" != "Darwin" ] && [ "$(uname -s 2>/dev/null)" != "Linux" ]; then
    for drv in c d e f g h; do
      for root in "/$drv/opt/Octave" "/$drv/Octave" "/$drv/GNU Octave" \
                  "/$drv/Program Files/GNU Octave" "/$drv/Program Files (x86)/GNU Octave" \
                  "/$drv/tools/Octave" "/$drv/Software/Octave"; do
        [ -d "$root" ] || continue
        for cand in "$root"/*/mingw64/bin/octave-cli.exe \
                    "$root"/*/bin/octave-cli.exe \
                    "$root"/*/mingw64/bin/octave.exe \
                    "$root"/*/bin/octave.exe; do
          if [ -x "$cand" ]; then
            KIND="octave"; ABSPATH="$cand"; ON_PATH="no"
            break 2
          fi
        done
      done
    done
  fi

  # 2.2 macOS
  if [ -z "$ABSPATH" ] && [ "$(uname -s 2>/dev/null)" = "Darwin" ]; then
    for cand in /Applications/Octave-*.app/Contents/Resources/usr/bin/octave-cli \
                /opt/homebrew/bin/octave-cli /usr/local/bin/octave-cli; do
      if [ -x "$cand" ]; then
        KIND="octave"; ABSPATH="$cand"; ON_PATH="no"; break
      fi
    done
  fi

  # 2.3 Linux
  if [ -z "$ABSPATH" ] && [ "$(uname -s 2>/dev/null)" = "Linux" ]; then
    for cand in /usr/bin/octave-cli /usr/local/bin/octave-cli /snap/bin/octave-cli \
                /usr/bin/octave /snap/bin/octave; do
      if [ -x "$cand" ]; then
        KIND="octave"; ABSPATH="$cand"; ON_PATH="no"; break
      fi
    done
  fi
fi

# ---------- 3. Octave 没有, 再找 MATLAB ----------

if [ -z "$ABSPATH" ]; then
  for drv in c d e f g h; do
    for cand in "/$drv/Program Files/MATLAB"/*/bin/matlab.exe \
                "/$drv/MATLAB"/*/bin/matlab.exe; do
      if [ -x "$cand" ]; then
        KIND="matlab"; ABSPATH="$cand"; ON_PATH="no"; break 2
      fi
    done
  done
  if [ -z "$ABSPATH" ]; then
    for cand in /Applications/MATLAB_R*.app/bin/matlab /usr/local/MATLAB/R*/bin/matlab; do
      if [ -x "$cand" ]; then
        KIND="matlab"; ABSPATH="$cand"; ON_PATH="no"; break
      fi
    done
  fi
fi

# ---------- 4. 输出 ----------

if [ -n "$ABSPATH" ]; then
  STATUS="FOUND"
  VERSION=$(probe_version "$ABSPATH")
  ABSPATH_WIN=$(to_win "$ABSPATH")
  [ -z "$ABSPATH_WIN" ] && ABSPATH_WIN="$ABSPATH"
  RC=0
else
  STATUS="NOT_FOUND"
  KIND="none"
  VERSION=""
  ABSPATH_WIN=""
  RC=1
fi

if [ "$JSON" -eq 1 ]; then
  # JSON 字符串里反斜杠与双引号必须转义(Windows 路径含 \), 否则调用方解析失败
  esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
  printf '{"status":"%s","kind":"%s","abspath":"%s","abspath_win":"%s","on_path":"%s","version":"%s"}\n' \
    "$STATUS" "$KIND" "$(esc "$ABSPATH")" "$(esc "$ABSPATH_WIN")" "$ON_PATH" "$(esc "$VERSION")"
  exit $RC
fi

if [ "$QUIET" -eq 1 ]; then
  echo "STATUS=$STATUS"
  echo "KIND=$KIND"
  echo "ABSPATH=$ABSPATH"
  echo "ABSPATH_WIN=$ABSPATH_WIN"
  echo "ON_PATH=$ON_PATH"
  echo "VERSION=$VERSION"
  if [ "$RC" -ne 0 ]; then
    echo "INSTALL_WIN=winget install GNU.Octave"
    echo "INSTALL_MAC=brew install octave"
    echo "INSTALL_LINUX=sudo apt install octave"
    echo "INSTALL_DOWNLOAD=https://www.octave.org/download.html"
  fi
  exit $RC
fi

# 人类可读报告
echo "=================================================="
echo " MATLAB / Octave 环境探测"
echo "=================================================="
if [ "$RC" -eq 0 ]; then
  echo "[OK]   找到运行时: $KIND"
  echo "       路径  : $ABSPATH"
  [ "$ABSPATH_WIN" != "$ABSPATH" ] && echo "       Win路径: $ABSPATH_WIN"
  echo "       版本  : $VERSION"
  if [ "$ON_PATH" = "yes" ]; then
    echo "       PATH  : 已在 PATH 中, 可直接调用命令名"
  else
    echo "       PATH  : 不在 PATH 中 —— 不影响使用, 请用上面的绝对路径调用"
    echo "               (无需用户手动配置环境变量)"
  fi
  echo ""
  echo "下一步: 跑完整体检(确认出图与数值功能正常)"
  echo "  \"$ABSPATH\" --no-gui -q --eval \"addpath('scripts'); R = env_probe();\""
  echo "  \"$ABSPATH\" --no-gui -q --eval \"addpath('scripts'); setup_env();\"  # 若包内含 setup_env.m"
else
  echo "[MISS] 未找到 Octave 或 MATLAB"
  echo ""
  echo "这说明当前环境无法执行 .m 代码。两条路:"
  echo "  A. 安装免费开源的 GNU Octave(推荐):"
  echo "     Windows : winget install GNU.Octave"
  echo "     macOS   : brew install octave"
  echo "     Ubuntu  : sudo apt install octave"
  echo "     下载页  : https://www.octave.org/download.html"
  echo "     国内镜像: https://mirrors.tuna.tsinghua.edu.cn/gnu/octave/windows/"
  echo "  B. 不安装, 走降级交付协议(见 SKILL.md 第 2 步):"
  echo "     交付方法 + 完整代码 + 基准实测输出对照, 并如实声明未实跑"
fi
echo "=================================================="
exit $RC
