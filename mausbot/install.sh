#!/usr/bin/env bash
# 三元实验室 · 安装脚本
# 把三个模型引擎实例合并进 ~/.openmausbot/config.json（自动备份，不覆盖其他配置）
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/config/config.json"
DATA_DIR="${OMB_DATA_DIR:-$HOME/.openmausbot}"
TARGET="$DATA_DIR/config.json"

echo "═══════════════════════════════════════════════════"
echo "  三元实验室 · MausBot 引擎安装"
echo "═══════════════════════════════════════════════════"
echo "  来源：$SRC"
echo "  目标：$TARGET"
echo ""

[ -f "$SRC" ] || { echo "✗ 找不到源配置：$SRC"; exit 1; }

mkdir -p "$DATA_DIR"

if [ -f "$TARGET" ]; then
  BACKUP="$TARGET.bak.$(date +%Y%m%d-%H%M%S)"
  cp "$TARGET" "$BACKUP"
  echo "✓ 已备份现有配置 → $BACKUP"
else
  echo "· 未发现现有配置，将新建"
fi

python3 - "$SRC" "$TARGET" <<'PY'
import json, sys

src_path, target_path = sys.argv[1], sys.argv[2]

with open(src_path, encoding='utf-8') as f:
    src = json.load(f)

try:
    with open(target_path, encoding='utf-8') as f:
        target = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    target = {}

instances = target.setdefault('instances', {})
added, kept = [], []
for key, inst in src.get('instances', {}).items():
    if key in instances:
        kept.append(key)
    else:
        instances[key] = inst
        added.append(key)

with open(target_path, 'w', encoding='utf-8') as f:
    json.dump(target, f, ensure_ascii=False, indent=2)

print(f"✓ 新增实例 {len(added)} 个：{', '.join(added) if added else '无'}")
if kept:
    print(f"· 已存在未覆盖：{', '.join(kept)}")
print(f"✓ 配置已写入 {target_path}")
PY

echo ""
echo "───────────────────────────────────────────────────"
echo "  接下来还有三步（手动，不可省略）："
echo ""
echo "  1. 填 API Key"
echo "     编辑 $TARGET"
echo "     把三个 <你的KEY> 换成真实密钥："
echo "       DEEPSEEK_API_KEY  → platform.deepseek.com"
echo "       MINIMAX_API_KEY   → platform.minimaxi.com（国内）"
echo "       HUNYUAN_API_KEY   → 腾讯云 TokenHub / MaaS 控制台"
echo ""
echo "  2. 重启 MausBot"
echo "     实例只在启动时读取，改完必须重启应用"
echo ""
echo "  3. 导入团队"
echo "     应用内  +  →  Import…  →  选择："
echo "       $(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/teams/triad-lab"
echo "     导入后给每个 Bot 绑定引擎（见 README 的对照表）"
echo ""
echo "  提醒：导入后连接默认关闭、例行任务默认暂停，"
echo "        请逐项确认后再打开。"
echo "───────────────────────────────────────────────────"
