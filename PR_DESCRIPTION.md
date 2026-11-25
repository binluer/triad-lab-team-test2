# 三元实验室 · DeepSeek / MiniMax / Hy4 三模型混合 Agent 团队包

用三款能力轴几乎不重叠的国产开源模型，编成一支能互相交活的五角色 AI 队伍。
面向 MausBot（OpenMausBot），采用官方 **BotMRR Markdown v2** 格式，可直接导入。

**场景：数据分析与研究。** 核心主张是 *口径先于计算* —— 先把指标口径写死，
再动手取数；跑完必须能一键重跑；图表不许误导；结论不许越界。

---

## 为什么要分五个角色

这三个模型的能力轴几乎不重叠，这才是组合的价值所在：

| 成员 | 引擎 | 独门能力 |
|------|------|----------|
| **墨衡**<br>Chief of Staff | DeepSeek-V4-Pro | 1M 上下文装下全局，负责编排与验收；世界知识最强开源模型 |
| **博闻**<br>深度研究 | DeepSeek-V4-Pro | 长文档一次读完不遗漏，推理比肩顶级闭源，负责带出处的结论 |
| **砺锋**<br>工程实现 | MiniMax-M3 | SWE-bench 69.4（开源第一）、Terminal-Bench 46.3，长工具链不丢目标 |
| **明眸**<br>图表与可视化审计 | Hy4 | 唯一同时具备**视觉理解 + Computer Use**，负责坐标轴截断、双轴可比性等误导性排查 |
| **守拙**<br>数据质量与统计风控 | MiniMax-M3 · 廉价档 | 异厂交叉验证 + **统计陷阱排查**（多重比较、数据窥探、辛普森悖论…） |

分工边界的意义不在"人多"，而在于**同一个模型既写又审没有意义**——守拙的独立性就是它的价值。

## 包含什么

```
triad-lab/
├── team.md                  团队定义（BotMRR Markdown v2）
│                            5 agents / 3 rooms / 4 playbooks / 3 routines / 4 skills
├── README.md                安装与说明
└── skills/
    ├── task-routing/        任务路由：归类 → 写完成标准（含重跑命令）→ 分派 → 收口
    ├── metric-definition/   指标口径定义：分子分母、时间窗、版本与生效日期
    ├── evidence-review/     证据复核：口径核对 + 统计陷阱排查 + 可复现性
    ├── ship-check/          分析交付检查：数据/口径/复现/一致性体检
    └── ui-audit/            图表与报告走查：视觉正确性 + 标注 + 数字一致性
```

> `team.mausteam.json` 按官方规范移至 `compat/`（它本应是 CI 构建产物，
> 官方明确写了 "Contributors never edit those files"）。旧版客户端导入时
> 把该文件复制进团队文件夹即可，新版客户端不需要它。

另有（不在团队文件夹内，团队包导入不含这些）：

- `config/config.json` —— `openai-compat` 驱动的四个引擎实例
- `install.sh` —— 合并引擎配置到 `~/.openmausbot/config.json`（自动备份原文件）
- `CHECKLIST.md` —— 五阶段落地清单、故障排查表、观察指标
- `publish.sh` —— 一键把本仓库发布为团队包

## 三个必须知道的前提

**1. 这三个模型都不是 claude / codex / grok CLI。**
必须用 `openai-compat` 驱动接入 `~/.openmausbot/config.json`，应用启动时读取，改完需重启。

**2. 导入格式不携带模型选择。**
这是官方刻意的安全设计（模板永远不带密钥、模型、电脑权限）。导入后需逐个 Bot 在模型选择器里绑定引擎：

| Bot | 引擎实例 | 模型 ID |
|-----|----------|---------|
| 墨衡 | DeepSeek V4 | `deepseek-v4-pro`（开思考模式） |
| 博闻 | DeepSeek V4 | `deepseek-v4-pro` |
| 砺锋 | MiniMax M3 | `MiniMax-M3` |
| 明眸 | Hy4 | `hy4` |
| 守拙 | MiniMax M3 · Batch | 廉价档位实例 |

**3. 导入后连接默认关闭、例行任务默认暂停。**
请逐项确认后再打开，不要一把全开。

## 三条规矩

1. **结论必须落盘** —— 写在聊天记录里的结论不算交付，换人接手就断了。
2. **交接必须点名 + 给路径** —— 不允许两个成员都以为对方在收尾。
3. **不可逆动作一律问人** —— 发送、删除、付费、发布、修改生产环境。

## 引擎接入信息

| 引擎 | base_url | 模型 ID | Key 来源 |
|------|----------|---------|----------|
| DeepSeek V4 | `https://api.deepseek.com/v1` | `deepseek-v4-pro` | platform.deepseek.com |
| MiniMax M3 | `https://api.minimaxi.com/v1`（国内）<br>`https://api.minimax.io/v1`（海外） | `MiniMax-M3` | platform.minimaxi.com |
| Hy4 | `https://api.hunyuan.cloud.tencent.com/v1` | `hy4` | 腾讯云 TokenHub / MaaS 控制台<br>（**访问范围必须勾选 hy4**） |

> DeepSeek 的 `deepseek-chat` / `deepseek-reasoner` 已于 2026-07-24 下线，请使用 `deepseek-v4-pro` / `deepseek-v4-flash`。

## 校验状态

- ✅ `compat/team.mausteam.json` 通过官方 `schema/team.schema.json` 严格校验（jsonschema）
- ✅ `team.md` frontmatter 必需字段齐全，agent key / color 枚举 / 引用关系全部合法
- ✅ 4 个 `SKILL.md` frontmatter 合法
- ✅ 三个端点连通性实测返回 401（非 404），确认 base_url 与模型 ID 正确

## 致谢

- [OpenMausBot](https://github.com/milind-soni/OpenMausBot) —— BotMRR Markdown v2 格式与团队包机制
- [openmausbot-teams](https://github.com/milind-soni/openmausbot-teams) —— 官方 schema 与范例

引擎能力数据来源：DeepSeek 官方公告 · MiniMax 官方页 · 腾讯混元 Hy4 发布资料 · xAI Grok Bot 文档

---

<sub>本团队包不携带任何凭据、密钥、对话记录、记忆或电脑访问权限。</sub>
