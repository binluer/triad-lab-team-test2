#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  安全写入 GitHub Token 到令牌文件
#
#  为什么需要它：
#    `GH_TOKEN=ghp_xxx bash publish.sh` 会让明文 token 进入：
#      - ~/.bash_history（shell 历史，Ctrl+R 就能翻出来）
#      - ps 进程列表（同机其他用户可直接看到）
#      - CI 日志（很多平台会打印全部环境变量）
#    写入 600 权限的文件则不会。
#
#  用法：
#    bash scripts/setup-token.sh              # 交互式粘贴（推荐，屏幕不回显）
#    bash scripts/setup-token.sh < token.txt  # 从文件导入
#    bash scripts/setup-token.sh --token ghp_xxx
#    bash scripts/setup-token.sh --show       # 显示当前 token 掩码
#    bash scripts/setup-token.sh --remove     # 删除令牌文件
#
#  生成位置（按此顺序探测）：
#    $GH_TOKEN_FILE
#    ~/.config/gh/token
#    ~/.config/triad-lab/token
#    <项目目录>/.token
# ─────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RED=$'\033[31m'; GRN=$'\033[32m'; YLW=$'\033[33m'; CYA=$'\033[36m'; DIM=$'\033[2m'; RST=$'\033[0m'
die()  { echo "${RED}✗ $*${RST}"; exit 1; }
ok()   { echo "${GRN}✓ $*${RST}"; }
info() { echo "${CYA}▸ $*${RST}"; }
warn() { echo "${YLW}! $*${RST}"; }

# 令牌文件位置：优先 GH_TOKEN_FILE，其次 ~/.config/gh/token，最后项目内 .token
if [ -n "${GH_TOKEN_FILE:-}" ]; then
  TOKEN_FILE="$GH_TOKEN_FILE"
elif [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/gh/token" ]; then
  TOKEN_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/gh/token"
else
  TOKEN_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/triad-lab/token"
fi

mask() { echo "${1:0:7}…${1: -4}"; }

# ── 子命令 ─────────────────────────────────────────────────
case "${1:-}" in
  --show)
  if [ -f "$TOKEN_FILE" ]; then
    T="$(tr -d ' \t\r\n' < "$TOKEN_FILE")"
    ok "令牌文件：$TOKEN_FILE"
    echo "  token: $(mask "$T")"
    echo "  权限: $(stat -c '%a' "$TOKEN_FILE" 2>/dev/null || stat -f '%Lp' "$TOKEN_FILE" 2>/dev/null || echo '?')"
  else
    echo "  尚未设置 token（预期位置：$TOKEN_FILE）"
  fi
  exit 0
  ;;

  --remove)
  if [ -f "$TOKEN_FILE" ]; then
    rm -f "$TOKEN_FILE"
    ok "已删除令牌文件：$TOKEN_FILE"
  else
    echo "  没有找到令牌文件（$TOKEN_FILE）"
  fi
  exit 0
  ;;

  --token)
  [ -n "${2:-}" ] || die "--token 需要一个值"
  NEW_TOKEN="$2"
  ;;

  "")
  # 交互式读取
  echo ""
  echo "  请粘贴 GitHub Token（粘贴时屏幕不回显，属正常现象）"
  echo "  获取地址：https://github.com/settings/tokens"
  echo "  所需权限：repo（私有仓库）或 public_repo（公开仓库）"
  echo ""
  if [ -t 0 ]; then
    read -r -s -p "  Token: " NEW_TOKEN
    echo ""
  else
    read -r -p "  Token: " NEW_TOKEN
  fi
  ;;

  *)
  [ -f "$1" ] || die "找不到文件：$1"
  NEW_TOKEN="$(tr -d ' \t\r\n' < "$1")"
  ;;
esac

# ── 校验格式 ───────────────────────────────────────────────
[ -n "${NEW_TOKEN:-}" ] || die "token 为空"

case "$NEW_TOKEN" in
  ghp_*|gho_*|github_pat_*) ;;
  *) warn "token 不像 GitHub PAT（应以 ghp_ / gho_ / github_pat_ 开头），仍要继续吗？(y/N)"
     read -r ans
     [ "$ans" = "y" ] || [ "$ans" = "Y" ] || die "已取消" ;;
esac

if [ ${#NEW_TOKEN} -lt 20 ]; then
  die "token 长度异常（${#NEW_TOKEN} 位），请检查是否粘贴完整"
fi

# ── 写入（权限 600）────────────────────────────────────────
mkdir -p "$(dirname "$TOKEN_FILE")"
umask 077
printf '%s' "$NEW_TOKEN" > "$TOKEN_FILE"
chmod 600 "$TOKEN_FILE"

ok "token 已写入：$TOKEN_FILE"
echo "  权限  : $(stat -c '%a' "$TOKEN_FILE" 2>/dev/null || stat -f '%Lp' "$TOKEN_FILE" 2>/dev/null || echo 600)"
echo "  值    : $(mask "$NEW_TOKEN")"

# 确认它能用
info "验证 token ..."
if command -v curl >/dev/null 2>&1; then
  # token 走 --config 临时文件，避免出现在 ps 进程列表
  _CFG="$(mktemp)"
  {
    echo 'header = "Authorization: Bearer '"${NEW_TOKEN}"'"'
    echo 'header = "Accept: application/vnd.github+json"'
  } > "$_CFG"
  chmod 600 "$_CFG"
  CODE=$(curl -s -o /tmp/_tk.json -w "%{http_code}" --config "$_CFG" https://api.github.com/user)
  rm -f "$_CFG"
  if [ "$CODE" = "200" ]; then
    LOGIN=$(python3 -c "import json;print(json.load(open('/tmp/_tk.json')).get('login','?'))" 2>/dev/null || echo '?')
    ok "验证通过，身份：${LOGIN}"
  else
    warn "token 验证返回 HTTP ${CODE}，可能无效或权限不足"
  fi
  rm -f /tmp/_tk.json
fi

echo ""
echo "${DIM}  接下来直接运行：bash publish.sh${RST}"
echo "${DIM}  撤销 token：https://github.com/settings/tokens${RST}"
