#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  三元实验室 · 一键发布到 GitHub
#
#  流程：建仓库 → 推分支 → 开 Pull Request
#
#  ── Token 安全说明 ───────────────────────────────────────
#  本脚本【不推荐】再用 `GH_TOKEN=ghp_xxx bash publish.sh` 这种写法：
#    - 明文 token 会进入 shell history（~/.bash_history）
#    - 会出现在 `ps` 进程列表里（同机其他用户可见）
#    - 部分 CI 日志会把环境变量整体打印出来
#
#  推荐按以下任一方式提供 token（脚本按此顺序自动探测）：
#
#    ① 令牌文件（最推荐）
#         bash scripts/setup-token.sh          # 交互式写入，权限自动设为 600
#         bash publish.sh
#       也可指定路径：GH_TOKEN_FILE=/path/to/token bash publish.sh
#
#    ② GitHub CLI（已登录时）
#         gh auth login && bash publish.sh
#
#    ③ 环境变量（仅限临时/CI，向后兼容，会打印提醒）
#         GH_TOKEN=ghp_xxx bash publish.sh
#
#  无论哪种方式，token 都不会写入 .git/config、不会出现在 remote URL 里。
#
#  ── 用法 ─────────────────────────────────────────────────
#    bash publish.sh                        → 发布到 Token 所属账号下
#    REPO=myrepo bash publish.sh            → 推到已有仓库
#    OWNER=myorg bash publish.sh            → 推到组织下（需 Org Administration→Write）
#    API_PUSH=1 bash publish.sh              → 强制走 API 推送（跳过 git push）
#
#  Token 权限：repo（私有）或 public_repo（公开），并需允许创建仓库。
# ─────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

REPO="${REPO:-triad-lab-team}"
BRANCH="${BRANCH:-feat/triad-lab-team}"
TITLE="${TITLE:-feat(triad): 三模型混合 Agent 团队包（MausBot BotMRR v2）}"
BASE="${BASE:-main}"
VISIBILITY="${VISIBILITY:-public}"
DRAFT="${DRAFT:-false}"
API_PUSH="${API_PUSH:-0}"

RED=$'\033[31m'; GRN=$'\033[32m'; YLW=$'\033[33m'; CYA=$'\033[36m'; DIM=$'\033[2m'; RST=$'\033[0m'
die()  { echo "${RED}✗ $*${RST}"; exit 1; }
info() { echo "${CYA}▸ $*${RST}"; }
ok()   { echo "${GRN}✓ $*${RST}"; }
warn() { echo "${YLW}! $*${RST}"; }

# ── 0. 解析 Token（优先文件，其次 gh CLI，最后环境变量）────
# 变量名内部用 _GH_TOK，避免与用户的 GH_TOKEN 混淆；不 export，防被子进程继承泄漏。
_GH_TOK=""
_TOK_SRC=""

load_token() {
  # ① 令牌文件
  local candidates=()
  [ -n "${GH_TOKEN_FILE:-}" ] && candidates+=("$GH_TOKEN_FILE")
  candidates+=(
    "${XDG_CONFIG_HOME:-$HOME/.config}/gh/token"
    "${XDG_CONFIG_HOME:-$HOME/.config}/triad-lab/token"
    "$SCRIPT_DIR/.token"
    "$SCRIPT_DIR/.github-token"
  )
  local f
  for f in "${candidates[@]}"; do
    if [ -f "$f" ]; then
      _GH_TOK="$(tr -d ' \t\r\n' < "$f")"
      _TOK_SRC="令牌文件"
      local perm
      perm="$(stat -c '%a' "$f" 2>/dev/null || stat -f '%Lp' "$f" 2>/dev/null || echo '')"
      if [ -n "$perm" ] && [ "$perm" != "600" ] && [ "$perm" != "400" ]; then
        warn "令牌文件权限是 ${perm}，建议改成 600：chmod 600 $f"
      fi
      break
    fi
  done

  # ② GitHub CLI
  if [ -z "$_GH_TOK" ] && command -v gh >/dev/null 2>&1; then
    _GH_TOK="$(gh auth token 2>/dev/null || true)"
    [ -n "$_GH_TOK" ] && _TOK_SRC="GitHub CLI (gh auth token)"
  fi

  # ③ 环境变量（兼容性兜底）
  if [ -z "$_GH_TOK" ] && [ -n "${GH_TOKEN:-}" ]; then
    _GH_TOK="$GH_TOKEN"
    _TOK_SRC="环境变量"
    warn "你正在用环境变量传 token —— 它可能留在 shell history 和进程列表里。"
    warn "建议改用：bash scripts/setup-token.sh"
  fi

  [ -n "$_GH_TOK" ] || die "找不到 token。请用以下任一方式提供：
    ① bash scripts/setup-token.sh              （交互写入令牌文件，最安全）
    ② gh auth login                            （用 GitHub CLI 登录）
    ③ GH_TOKEN=ghp_xxx bash publish.sh         （临时用，会留痕）"
}

# 掩码显示，永不打印完整 token
mask() { echo "${_GH_TOK:0:7}…${_GH_TOK: -4}"; }

echo "═══════════════════════════════════════════════════"
echo "  三元实验室 · 发布到 GitHub"
echo "═══════════════════════════════════════════════════"
echo ""

load_token
info "Token 来源：${_TOK_SRC}（$(mask)）"

command -v git >/dev/null || die "需要 git"
command -v curl >/dev/null || die "需要 curl"

# ── curl 认证头走临时配置文件 ────────────────────────────────
# 直接用 curl -H "Authorization: Bearer $TOKEN" 会让 token 出现在
# `ps aux` 进程列表里（同机其他用户可见）。改用 --config 从临时文件读取，
# 调用结束后立即删除。
_CURL_CFG="$(mktemp)"
trap 'rm -f "$_CURL_CFG"' EXIT
{
  echo 'header = "Authorization: Bearer '"${_GH_TOK}"'"'
  echo 'header = "Accept: application/vnd.github+json"'
} > "$_CURL_CFG"
chmod 600 "$_CURL_CFG"

AUTH=(--config "$_CURL_CFG")

# ── 1. 校验身份 ────────────────────────────────────────────
info "校验 Token ..."
CODE=$(curl -s -o /tmp/_u.json -w "%{http_code}" "${AUTH[@]}" https://api.github.com/user)
[ "$CODE" = "200" ] || die "Token 无效（HTTP ${CODE}）。请检查令牌来源。"
LOGIN=$(python3 -c "import json;print(json.load(open('/tmp/_u.json')).get('login','?'))")
ok "Token 有效，身份：${LOGIN}"

OWNER="${OWNER:-$LOGIN}"
ok "发布目标：${OWNER}/${REPO}"

# ── 2. 建仓 / 复用仓库 ─────────────────────────────────────
info "校验仓库创建权限 ..."
PERM=$(curl -s -o /tmp/_p.json -w "%{http_code}" -X POST "${AUTH[@]}" \
  -H "Content-Type: application/json" \
  "https://api.github.com/user/repos" \
  -d "{\"name\":\"${REPO}\",\"description\":\"三模型混合 Agent 团队 · MausBot 团队包\",\"private\":$( [ "$VISIBILITY" = "private" ] && echo true || echo false ),\"auto_init\":true}")

if [ "$PERM" = "201" ]; then
  ok "仓库已创建：${OWNER}/${REPO}"
elif [ "$PERM" = "422" ]; then
  ok "仓库已存在，直接使用：${OWNER}/${REPO}"
else
  MSG=$(python3 -c "import json;d=json.load(open('/tmp/_p.json'));print(d.get('message','未知错误'))" 2>/dev/null || echo "未知错误")
  die "无法创建/访问仓库（HTTP ${PERM}）：${MSG}
    Token 可能缺少 repo 权限，或在组织内缺少 Administration→Write。
    可改用已有仓库：REPO=你的仓库名 bash publish.sh"
fi

# ── 3. 准备分支 ────────────────────────────────────────────
info "准备分支 ${BRANCH} ..."
git rev-parse --git-dir >/dev/null 2>&1 || die "当前目录不是 git 仓库"

# 清理上次中断留下的 rebase 状态（否则所有 git 操作都会报错）
if [ -d ".git/rebase-merge" ] || [ -d ".git/rebase-apply" ]; then
  warn "检测到未完成的 rebase 状态，先中止 ..."
  git rebase --abort >/dev/null 2>&1 || rm -rf .git/rebase-merge .git/rebase-apply
  ok "rebase 状态已清理"
fi

# 凭证扫描：绝不允许真实密钥进仓库
info "扫描待提交内容中的密钥 ..."
if git grep -I -n -E "ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-[A-Za-z0-9]{24,}|AKID[A-Za-z0-9]{20,}|eyJ[A-Za-z0-9_-]{40,}" -- . 2>/dev/null | grep -v "^$" | head -5; then
  die "检测到疑似真实凭证，已中止发布。
    请先把这些占位符改掉（例如 <你的KEY>），再重新运行。"
fi
ok "凭证扫描通过，无真实密钥"

git checkout -q -B "$BRANCH"
git add -A
if git diff --cached --quiet; then
  warn "没有待提交的改动（内容与上次一致）"
else
  git commit -q -m "$TITLE"
  ok "已提交"
fi

# ── 4. 推送（git push，失败/超时则走 API 兜底）─────────────
PUSH_OK=0
if [ "$API_PUSH" != "1" ]; then
  info "推送到 origin ..."
  git remote remove origin 2>/dev/null || true
  # remote URL 里【不含 token】——凭证通过 GIT_ASKPASS 临时提供
  git remote add origin "https://github.com/${OWNER}/${REPO}.git"

  # 临时 askpass：只在需要时把 token 交给 git，不落盘、不进 config
  ASKPASS="$(mktemp)"
  cat > "$ASKPASS" <<'ASKPASS_EOF'
#!/bin/sh
case "$1" in
  *Username*) echo "x-access-token" ;;
  *Password*) cat "$TRIA_TOKEN_FILE" ;;
  *) echo "" ;;
esac
ASKPASS_EOF
  chmod 700 "$ASKPASS"

  _TOK_FILE="$(mktemp)"
  printf '%s' "$_GH_TOK" > "$_TOK_FILE"
  chmod 600 "$_TOK_FILE"

  export TRIA_TOKEN_FILE="$_TOK_FILE"
  export GIT_ASKPASS="$ASKPASS"
  export GIT_TERMINAL_PROMPT=0

  # timeout 存在就用它兜住"git push 卡死"（受限网络下 git 协议可能挂起）
  PUSH_CMD=(git push -u origin "$BRANCH")
  if command -v timeout >/dev/null 2>&1; then
    if timeout 90 "${PUSH_CMD[@]}" 2>&1 | tail -3; then
      PUSH_OK=1
    else
      warn "git push 未在 90 秒内完成或失败"
    fi
  else
    "${PUSH_CMD[@]}" 2>&1 | tail -3 && PUSH_OK=1 || warn "git push 失败"
  fi

  unset TRIA_TOKEN_FILE GIT_ASKPASS GIT_TERMINAL_PROMPT
  rm -f "$ASKPASS" "$_TOK_FILE"
  ok "凭据已从临时文件清除"
fi

# ── 5. API 兜底推送 ────────────────────────────────────────
if [ "$PUSH_OK" != "1" ]; then
  info "改用 GitHub API 推送（绕开 git 协议，适用于受限网络）..."
  # token 走环境变量，不走命令行参数（命令行会出现在 ps 进程列表）
  TRIA_GH_TOKEN="$_GH_TOK" python3 "$SCRIPT_DIR/scripts/git_push_api.py" \
    --owner "$OWNER" --repo "$REPO" \
    --branch "$BRANCH" --base "$BASE" --message "$TITLE" \
    || die "API 推送也失败了，请检查网络与仓库权限。"
  ok "API 推送成功"
else
  ok "推送成功"
fi

# remote URL 保持干净（本来就没有 token，这里再确认一次）
git remote set-url origin "https://github.com/${OWNER}/${REPO}.git" 2>/dev/null || true

# ── 6. 开 PR ───────────────────────────────────────────────
info "创建 Pull Request ..."
BODY_FILE="$SCRIPT_DIR/PR_DESCRIPTION.md"
PR_BODY=""
[ -f "$BODY_FILE" ] && PR_BODY=$(cat "$BODY_FILE")

# 通过 stdin 传参，避免 body 里的特殊字符破坏 shell 引号
PR_JSON=$(python3 - "$TITLE" "$BRANCH" "$BASE" "$DRAFT" <<'PY'
import json, sys
title, head, base, draft = sys.argv[1:5]
body = sys.stdin.read()
print(json.dumps({"title": title, "head": head, "base": base,
                  "body": body, "draft": draft.lower() == "true"},
                 ensure_ascii=False))
PY
<<< "$PR_BODY")

create_pr() {
  curl -s -X POST "${AUTH[@]}" -H "Content-Type: application/json" \
    "https://api.github.com/repos/${OWNER}/${REPO}/pulls" -d "$PR_JSON"
}

RESP=$(create_pr)

# 422 且原因是「无共同祖先」→ 本地仓库与远程 base 不同源
# （常见于重新 git init、从 zip 解压、或远程仓库是新建的）
# 用 API 重建提交（以远程 base 为父），不依赖 git fetch/rebase——
# 受限网络下 git 协议常常连不通。
if printf '%s' "$RESP" | grep -q "no history in common"; then
  warn "本地分支与远程 ${BASE} 没有共同祖先（本地仓库是独立初始化的）。"
  info "用 API 以远程 ${BASE} 为父重建提交 ..."
  if TRIA_GH_TOKEN="$_GH_TOK" python3 "$SCRIPT_DIR/scripts/git_push_api.py" \
      --owner "$OWNER" --repo "$REPO" --branch "$BRANCH" \
      --base "$BASE" --message "$TITLE" --rebase-on-base; then
    ok "重建完成，重新创建 PR ..."
    RESP=$(create_pr)
  else
    warn "重建失败，可手动处理：git fetch origin && git rebase origin/${BASE}"
  fi
fi

PR_URL=$(printf '%s' "$RESP" | python3 -c "
import json,sys
try:
    d=json.load(sys.stdin); print(d.get('html_url') or '')
except Exception: print('')
")

if [ -n "$PR_URL" ]; then
  ok "Pull Request 已创建"
  echo ""
  echo "  ${PR_URL}"
  echo ""
  echo "${DIM}  提醒：config/config.json 里的 <你的KEY> 是占位符，"
  echo "  请在本地替换成真实密钥，但不要提交进仓库。${RST}"
else
  printf '%s' "$RESP" | python3 -c "
import json,sys
try:
    d=json.load(sys.stdin)
    print('${RED}✗ PR 创建失败：'+str(d.get('message'))+'（'+str(d.get('status',''))+'）${RST}')
except Exception:
    print('${RED}✗ PR 创建失败${RST}')
" 2>/dev/null || warn "PR 创建失败，但分支已推送成功，可在网页上手动开 PR。"
fi

echo ""
echo "═══════════════════════════════════════════════════"
ok "全部完成"
echo "  仓库：https://github.com/${OWNER}/${REPO}"
echo "  分支：${BRANCH}"
echo ""
echo "  下一步："
echo "   1. 在 PR 页面审阅改动"
echo "   2. 合并后别人就能通过 MausBot 的 Import 导入这个团队"
echo "═══════════════════════════════════════════════════"
