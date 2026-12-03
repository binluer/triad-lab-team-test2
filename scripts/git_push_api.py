#!/usr/bin/env python3
"""
用 GitHub Git Database API 推送分支 —— git push 的兜底方案。

为什么需要它：
    某些网络环境（受限代理、慢速出口、GitHub git 协议被限速）下，
    `git push` 会【挂起不返回】，而不是干净地报错失败。
    直接走 REST API（git refs / blobs / trees / commits）不依赖 git 协议，
    通常几秒内完成，且能精确控制提交内容。

用法：
    TRIA_GH_TOKEN=ghp_xxx python3 scripts/git_push_api.py \
        --owner myuser --repo myrepo \
        --branch feat/xxx --base main --message "提交信息"

注意：token 必须通过【环境变量 TRIA_GH_TOKEN】传入，不要用命令行参数——
命令行参数会出现在 `ps aux` 进程列表里，同机其他用户可以直接看到。
"""

import argparse
import base64
import hashlib
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request

API = "https://api.github.com"


def req(method, url, token, body=None):
    data = json.dumps(body).encode("utf-8") if body is not None else None
    r = urllib.request.Request(
        url, data=data, method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github+json",
            "Content-Type": "application/json",
            "User-Agent": "workbuddy-triad-lab",
        },
    )
    try:
        with urllib.request.urlopen(r, timeout=90) as resp:
            raw = resp.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", "replace")[:400]
        raise RuntimeError(f"HTTP {e.code}: {detail}") from None
    except urllib.error.URLError as e:
        raise RuntimeError(f"网络错误: {e.reason}") from None


# ── 敏感信息扫描 ────────────────────────────────────────────
import re

SECRET_PATTERNS = [
    (re.compile(rb"ghp_[A-Za-z0-9]{20,}"), "GitHub PAT"),
    (re.compile(rb"gho_[A-Za-z0-9]{20,}"), "GitHub OAuth token"),
    (re.compile(rb"github_pat_[A-Za-z0-9_]{20,}"), "GitHub fine-grained PAT"),
    (re.compile(rb"sk-[A-Za-z0-9]{24,}"), "OpenAI/同类 API key"),
    (re.compile(rb"AKID[A-Za-z0-9]{20,}"), "腾讯云 SecretId"),
    (re.compile(rb"eyJ[A-Za-z0-9_-]{40,}"), "JWT"),
]


def scan_secrets(paths, root):
    hits = []
    for p in paths:
        full = os.path.join(root, p)
        if not os.path.isfile(full):
            continue
        with open(full, "rb") as fh:
            data = fh.read()
        for pat, name in SECRET_PATTERNS:
            if pat.search(data):
                hits.append((p, name))
                break
    return hits


def rebuild_on_base(rapi, token, base, branch, files, root, message):
    """以远程 base 分支的提交为父，重建分支提交。

    用途：本地仓库是独立初始化时（git init / 从 zip 解压），本地分支与远程
    base 没有共同祖先，GitHub 会拒绝创建 PR（422 no history in common）。
    这里直接用 API 以远程 base 的 SHA 为 parent 造一个新提交，天然带共同祖先，
    且【不依赖 git fetch / git rebase】——受限网络下 git 协议常常连不通。
    """
    ref = req("GET", f"{rapi}/git/ref/heads/{base}", token)
    base_sha = ref["object"]["sha"]
    print(f"  远程 {base} = {base_sha[:10]}")

    tree_items = []
    for f in files:
        full = os.path.join(root, f)
        with open(full, "rb") as fh:
            content = fh.read()
        mode = "100755" if os.access(full, os.X_OK) else "100644"
        blob = req("POST", f"{rapi}/git/blobs", token, {
            "content": base64.b64encode(content).decode(),
            "encoding": "base64",
        })
        tree_items.append({
            "path": f, "mode": mode, "type": "blob", "sha": blob["sha"],
        })

    tree = req("POST", f"{rapi}/git/trees", token, {
        "base_tree": base_sha, "tree": tree_items,
    })
    commit = req("POST", f"{rapi}/git/commits", token, {
        "message": message, "tree": tree["sha"], "parents": [base_sha],
    })

    try:
        req("PATCH", f"{rapi}/git/refs/heads/{branch}", token, {"sha": commit["sha"]})
    except RuntimeError:
        req("POST", f"{rapi}/git/refs", token, {
            "ref": f"refs/heads/{branch}", "sha": commit["sha"],
        })
    print(f"✓ 已基于远程 {base} 重建提交 {commit['sha'][:10]}（{len(files)} 个文件）")
    return commit["sha"]


def verify(rapi, token, files, root, tree_items):
    """逐文件比对远程 blob SHA 与本地 git blob SHA，确认零失真。"""
    mismatched = []
    for f, item in zip(files, tree_items):
        full = os.path.join(root, f)
        with open(full, "rb") as fh:
            data = fh.read()
        local_sha = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()
        if local_sha != item["sha"]:
            mismatched.append(f)
    if mismatched:
        print(f"✗ 内容校验不一致: {mismatched}", file=sys.stderr)
        return 1
    print(f"✓ 内容校验通过（{len(files)} 个文件远程 SHA 与本地逐一比对一致）")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--owner", required=True)
    ap.add_argument("--repo", required=True)
    ap.add_argument("--branch", required=True)
    ap.add_argument("--base", default="main")
    ap.add_argument("--message", required=True)
    ap.add_argument("--dir", default=".", help="本地仓库目录")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--rebase-on-base", action="store_true",
                    help="强制以远程 base 为父重建提交（解决无共同祖先）")
    args = ap.parse_args()

    # Token 从环境变量读取【而非命令行参数】——
    # 命令行参数会出现在 `ps aux` 里，同机其他用户可直接看到。
    token = os.environ.get("TRIA_GH_TOKEN", "")
    if not token:
        print("✗ 缺少环境变量 TRIA_GH_TOKEN", file=sys.stderr)
        return 1

    root = os.path.abspath(args.dir)
    rapi = f"{API}/repos/{args.owner}/{args.repo}"

    # 1. 本地文件清单（用 git ls-files，遵守 .gitignore）
    try:
        out = subprocess.run(
            ["git", "-C", root, "ls-files", "-z"],
            capture_output=True, check=True, text=True,
        ).stdout
    except (subprocess.CalledProcessError, FileNotFoundError):
        print("✗ 不是 git 仓库或缺少 git", file=sys.stderr)
        return 1
    files = [f for f in out.split("\0") if f]

    # 2. 敏感信息扫描
    hits = scan_secrets(files, root)
    if hits:
        print("✗ 检测到疑似真实凭证，已中止：", file=sys.stderr)
        for p, name in hits:
            print(f"   {p} → {name}", file=sys.stderr)
        return 1
    print(f"✓ 凭证扫描通过（{len(files)} 个文件）")

    # 3. 取基准分支
    try:
        ref = req("GET", f"{rapi}/git/ref/heads/{args.base}", token)
        base_sha = ref["object"]["sha"]
    except RuntimeError:
        # 基准分支不存在 → 用仓库的默认分支，再不行就用空树
        try:
            info = req("GET", rapi, token)
            dbr = info.get("default_branch", "main")
            ref = req("GET", f"{rapi}/git/ref/heads/{dbr}", token)
            base_sha = ref["object"]["sha"]
            print(f"  基准分支 {args.base} 不存在，改用 {dbr}")
        except RuntimeError:
            base_sha = None
            print(f"  基准分支 {args.base} 不存在，将创建空树作为起点")
    if base_sha:
        print(f"  基准 {args.base} @ {base_sha[:10]}")

    # 4. 建 blob + tree
    tree_items = []
    for f in files:
        full = os.path.join(root, f)
        with open(full, "rb") as fh:
            content = fh.read()
        mode = "100755" if os.access(full, os.X_OK) else "100644"
        blob = req("POST", f"{rapi}/git/blobs", token, {
            "content": base64.b64encode(content).decode(),
            "encoding": "base64",
        })
        tree_items.append({
            "path": f, "mode": mode, "type": "blob", "sha": blob["sha"],
        })

    if args.dry_run:
        print(f"[dry-run] 将推送 {len(tree_items)} 个文件到 {args.branch}")
        return 0

    # 4.5 检测分支与 base 是否同源（无共同祖先 → PR 会被拒）
    if not args.rebase_on_base and base_sha:
        try:
            cmp = req("GET", f"{rapi}/compare/{args.base}...{args.branch}", token)
            status = cmp.get("status", "")
            if status in ("diverged", "behind") or cmp.get("behind_by", 0) > 0:
                # 分支落后或分叉 —— 若落后说明不是从 base 切出的
                pass
        except RuntimeError:
            pass
        # 用 compare API 直接查共同祖先更可靠
        try:
            cmp2 = req("GET", f"{rapi}/compare/{args.base}...{args.branch}", token)
            if cmp2.get("status") == "diverged" and cmp2.get("behind_by", 0) > 0:
                print(f"  检测到分支落后于 base {cmp2['behind_by']} 个提交，"
                      f"将以远程 base 为父重建")
                args.rebase_on_base = True
        except RuntimeError as e:
            if "No common ancestor" in str(e):
                print("  检测到分支与 base 无共同祖先，将以远程 base 为父重建")
                args.rebase_on_base = True

    if args.rebase_on_base and base_sha:
        commit_sha = rebuild_on_base(rapi, token, args.base, args.branch,
                                     files, root, args.message)
        return verify(rapi, token, files, root, tree_items)

    tree_body = {"tree": tree_items}
    if base_sha:
        tree_body["base_tree"] = base_sha
    tree = req("POST", f"{rapi}/git/trees", token, tree_body)

    # 5. 建 commit
    parents = [base_sha] if base_sha else []
    commit_body = {"message": args.message, "tree": tree["sha"]}
    if parents:
        commit_body["parents"] = parents
    commit = req("POST", f"{rapi}/git/commits", token, commit_body)

    # 6. 更新 ref（分支不存在则创建）
    try:
        req("PATCH", f"{rapi}/git/refs/heads/{args.branch}", token, {"sha": commit["sha"]})
        action = "已更新"
    except RuntimeError:
        req("POST", f"{rapi}/git/refs", token, {
            "ref": f"refs/heads/{args.branch}", "sha": commit["sha"],
        })
        action = "已创建"

    print(f"✓ 分支 {args.branch} 已更新，提交 {commit['sha'][:10]}，{len(tree_items)} 个文件")
    return verify(rapi, token, files, root, tree_items)


if __name__ == "__main__":
    sys.exit(main())
