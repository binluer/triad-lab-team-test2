#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  三元实验室 · 一键发布到 GitHub
#
#  流程：建仓库 → 推分支 → 开 Pull Request
#  前置：你需要一个带 repo 权限的 GitHub Token
#
#  用法：
#    GH_TOKEN=ghp_xxx bash publish.sh
#      → OWNER 缺省为 Token 所属账号，即发布到你自己的账号下
#    GH_TOKEN=ghp_xxx REPO=myrepo bash publish.sh
#      → 推到已有仓库
#    GH_TOKEN=ghp_xxx OWNER=myorg bash publish.sh
#      → 推到组织下（需 Org 的 Administration→Write）
#
#  Token 权限要求：repo（私有）或 public_repo（公开），
#  并需允许创建仓库（组织内还需 Org 的 Administration → Write）。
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

RED=$'\033[31m'; GRN=$'\033[32m'; YLW=$'\033[33m'; CYA=$'\033[36m'; DIM=$'\033[2m'; RST=$'\033[0m'

die()  { echo "${RED}✗ $*${RST}"; exit 1; }
info() { echo "${CYA}▸ $*${RST}"; }
ok()   { echo "${GRN}✓ $*${RST}"; }
warn() { echo "${YLW}! $*${RST}"; }

echo "═══════════════════════════════════════════════════"
echo "  三元实验室 · 发布到 GitHub"
echo "═══════════════════════════════════════════════════"
echo ""

# ── 1. 校验 ────────────────────────────────────────────────
[ -n "${GH_TOKEN:-}" ] || die "缺少 GH_TOKEN。请这样运行：
    GH_TOKEN=ghp_xxx bash publish.sh
    （OWNER 不填就发布到你自己的账号下）"

command -v git >/dev/null || die "需要 git"
command -v curl >/dev/null || die "需要 curl"

AUTH=(-H "Authorization: Bearer ${GH_TOKEN}" -H "Accept: application/vnd.github+json")

info "校验 Token ..."
CODE=$(curl -s -o /tmp/_u.json -w "%{http_code}" "${AUTH[@]}" https://api.github.com/user)
[ "$CODE" = "200" ] || die "Token 无效（HTTP $CODE）。请检查 GH_TOKEN。"
LOGIN=$(python3 -c "import json;print(json.load(open('/tmp/_u.json')).get('login','?'))")
ok "Token 有效，身份：${LOGIN}"

# OWNER 缺省 → 发布到 Token 所属账号下（个人仓库场景）
OWNER="${OWNER:-$LOGIN}"
ok "发布目标：${OWNER}/${REPO}"

# 确认能写
info "校验仓库创建权限 ..."
PERM=$(curl -s -o /tmp/_p.json -w "%{http_code}" -X POST "${AUTH[@]}" \
  -H "Content-Type: application/json" \
  "https://api.github.com/user/repos" \
  -d "{\"name\":\"${REPO}\",\"description\":\"三模型混合 Agent 团队 · MausBot 团队包\",\"private\":$( [ "$VISIBILITY" = "private" ] && echo true || echo false ),\"auto_init\":true}")

if [ "$PERM" = "201" ]; then
  ok "仓库已创建：${LOGIN}/${REPO}"
  CREATED=1
elif [ "$PERM" = "422" ]; then
  ok "仓库已存在，直接使用：${LOGIN}/${REPO}"
  CREATED=0
else
  MSG=$(python3 -c "import json;d=json.load(open('/tmp/_p.json'));print(d.get('message','未知错误'))" 2>/dev/null || echo "未知错误")
  die "无法创建/访问仓库（HTTP ${PERM}）：${MSG}
    你的 Token 很可能缺少 repo 权限，或在组织内缺少 Administration→Write。
    可改用已有仓库：REPO=你的仓库名 bash publish.sh"
fi

# ── 2. 准备分支 ───────────────────────────────────────────
info "准备分支 ${BRANCH} ..."
git rev-parse --git-dir >/dev/null 2>&1 || die "当前目录不是 git 仓库"
git checkout -q -B "$BRANCH"
git add -A
if git diff --cached --quiet; then
  warn "没有待提交的改动（内容与上次一致）"
else
  git commit -q -m "$TITLE" || true
  ok "已提交"
fi

# ── 3. 推送 ───────────────────────────────────────────────
info "推送到 origin ..."
git remote remove origin 2>/dev/null || true
git remote add origin "https://oauth2:${GH_TOKEN}@github.com/${OWNER}/${REPO}.git"
if git push -u origin "$BRANCH" 2>&1 | tail -3; then
  ok "推送成功"
else
  die "推送失败"
fi
# 立刻移除 URL 里的 token，避免留在 .git/config
git remote set-url origin "https://github.com/${OWNER}/${REPO}.git"
ok "已清理 remote URL 中的凭据"

# ── 4. 开 PR ──────────────────────────────────────────────
info "创建 Pull Request ..."
BODY_FILE="$SCRIPT_DIR/PR_DESCRIPTION.md"
PR_BODY=""
[ -f "$BODY_FILE" ] && PR_BODY=$(cat "$BODY_FILE")

PR_JSON=$(python3 - "$TITLE" "$BRANCH" "$BASE" "$PR_BODY" "$DRAFT" <<'PY'
import json,sys
title,head,base,body,draft = sys.argv[1:6]
print(json.dumps({
  "title":title,"head":head,"base":base,"body":body,
  "draft": draft.lower()=="true"
}, ensure_ascii=False))
PY
)

RESP=$(curl -s -X POST "${AUTH[@]}" -H "Content-Type: application/json" \
  "https://api.github.com/repos/${OWNER}/${REPO}/pulls" -d "$PR_JSON")
PR_URL=$(python3 -c "
import json,sys
d=json.loads('''$RESP''')
print(d.get('html_url') or '')
" 2>/dev/null || echo "")

if [ -n "$PR_URL" ]; then
  ok "Pull Request 已创建"
  echo ""
  echo "  ${PR_URL}"
  echo ""
  echo "${DIM}  在 PR 页面把 config/config.json 里的 <你的KEY> 换成占位提示，"
  echo "  不要把真实密钥提交进仓库。${RST}"
else
  python3 -c "
import json
d=json.loads('''$RESP''')
print('${RED}✗ PR 创建失败：'+str(d.get('message'))+'（'+str(d.get('status',''))+')${RST}')
" 2>/dev/null || warn "PR 创建失败，但分支已推送成功，可在网页上手动开 PR。"
fi

echo ""
echo "═══════════════════════════════════════════════════"
ok "全部完成"
echo "  仓库：https://github.com/${OWNER}/${REPO}"
echo "  分支：${BRANCH}"
echo ""
echo "  下一步："
echo "   1. 在 PR 里贴上 PR_DESCRIPTION.md 的内容"
echo "   2. review 后合并"
echo "   3. 别人就能通过 MausBot 的 Import 导入这个团队"
echo "═══════════════════════════════════════════════════"
