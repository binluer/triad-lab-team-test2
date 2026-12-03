# 三元实验室 · triad-lab-team

用三款能力轴几乎不重叠的国产开源模型，编成一支能互相交活的 **五角色 AI 队伍**，
面向 MausBot（OpenMausBot），可直接导入使用。

| 角色 | 引擎 | 定位 | 独占能力 |
|------|------|------|----------|
| **墨衡** | DeepSeek-V4-Pro | 总调度 · Chief of Staff | 1M 上下文、复杂推理、深度研究 |
| **博闻** | DeepSeek-V4-Pro | 深度研究与尽调 | 长文档一次读完、中文写作 |
| **砺锋** | MiniMax-M3 | 工程实现 | SWE-bench 开源第一、长工具链轨迹可审计 |
| **明眸** | Hy4 | 图表与可视化审计 | 唯一同时具备视觉理解 + Computer Use |
| **守拙** | MiniMax-M3 廉价档 | 数据质量与统计风控 | 异厂交叉验证、批量例行任务 |

**核心主张：口径先于计算** —— 先把指标口径写死，再动手取数；跑完必须能一键重跑；
图表不许误导；结论不许越界。

## 快速开始

```bash
git clone https://github.com/binluer/triad-lab-team.git
cd triad-lab-team

# 1. 合并引擎配置到 ~/.openmausbot/config.json（自动备份原文件）
bash mausbot/install.sh

# 2. 编辑 ~/.openmausbot/config.json，把三处 <你的KEY> 换成真实 API Key

# 3. 重启 MausBot，应用内 → + → Import… → 选择 mausbot/teams/triad-lab

# 4. 逐个 Bot 在模型选择器里绑定引擎（映射见下方表格）
```

### 引擎绑定映射

| Bot | 实例 | base_url | model |
|-----|------|----------|-------|
| 墨衡 | `deepseek-v4` | `https://api.deepseek.com/v1` | `deepseek-v4-pro` |
| 博闻 | `deepseek-v4` | `https://api.deepseek.com/v1` | `deepseek-v4-pro` |
| 砺锋 | `minimax-m3` | `https://api.minimaxi.com/v1` | `MiniMax-M3` |
| 明眸 | `hy4` | `https://api.hunyuan.cloud.tencent.com/v1` | `hy4` |
| 守拙 | `minimax-m3-flash` | `https://api.minimaxi.com/v1` | `MiniMax-M2.7` |

## 目录结构

```
triad-lab-team/
├── README.md                        本文件
├── CHECKLIST.md                     五阶段落地清单 + 故障排查表
├── team.md                          方案总文档（角色设计 + 实用方法）
├── index.html                       交互式作战手册
├── publish.sh                       一键建仓 → 推分支 → 开 PR
├── mausbot/
│   ├── install.sh                   合并引擎配置到 ~/.openmausbot/config.json
│   ├── config/config.json           4 个 openai-compat 引擎实例
│   ├── compat/team.mausteam.json    旧版客户端兼容清单
│   └── teams/triad-lab/             ← MausBot 导入这个文件夹
│       ├── team.md                  BotMRR Markdown v2 团队定义
│       ├── README.md
│       └── skills/
│           ├── task-routing/        任务路由（含完成标准模板）
│           ├── metric-definition/   指标口径定义
│           ├── evidence-review/     证据复核 + 统计陷阱排查
│           ├── ship-check/          分析交付检查
│           └── ui-audit/            图表与报告走查
```

> `compat/team.mausteam.json` 按官方规范放在团队文件夹之外——它是 CI 构建产物，
> 官方明确写了 "Contributors never edit those files"。旧版客户端导入时把它复制进
> 团队文件夹即可，新版客户端不需要。

## 验证状态

- ✅ `compat/team.mausteam.json` 通过官方 `schema/team.schema.json` 严格校验
- ✅ `team.md` frontmatter 字段齐全（17 项），所有引用（chiefOfStaff / playbooks /
  skills / routine.agent / room 成员）均有效
- ✅ 团队文件夹结构符合官方导入规范（无多余文件）
- ✅ 三个模型端点连通性验证通过（返回 401 而非 404，base_url 与 model ID 均正确）

## 三条硬性注意事项

1. **别让同一个 Bot 写完再自审** —— 自我验证无效，异厂复核才是降幻觉最有效的手段。
2. **总调度（墨衡）绝不能自己干活** —— 否则整队退化成单 Bot。
3. **每个任务都要写完成定义** —— 否则你只会拿到一个"看起来做完了"的 90%。

## 许可

团队配置与文档以 MIT 许可开放。MausBot 本体为 Apache 2.0，版权归其作者所有。
