# 三元实验室 · Triad Lab

一支用三款互补国产开源模型编成的五角色 AI 队伍，**面向数据分析与研究场景**。

| 成员 | 引擎 | 定位 | 独门能力 |
|------|------|------|----------|
| **墨衡** | DeepSeek-V4-Pro | 总调度 | 1M 上下文装下全局，负责编排与验收 |
| **博闻** | DeepSeek-V4-Pro | 数据研究与口径分析 | 世界知识最强开源模型，负责口径、证据与结论表述 |
| **砺锋** | MiniMax-M3 | 数据工程实现 | 长工具链不丢目标（SWE-bench 领先），负责取数与可复现脚本 |
| **明眸** | Hy4 | 图表与可视化审计 | 唯一具备视觉理解 + Computer Use，负责图表与界面的视觉审计 |
| **守拙** | MiniMax-M3 · 廉价档 | 数据质量与统计风控 | 异厂交叉验证 + 统计陷阱排查，负责挑毛病 |

**这个场景的核心主张**：*口径先于计算*。四个 Skill 全部围绕这条主线——先定死指标口径，
再动手取数；跑完必须能一键重跑；图表不许误导；结论不许越界。

## 安装

**方式一：直接导入（推荐）**

在 MausBot 里 **+ → Import…**，选择本文件夹或其中的 `team.md`。
导入前有预览页，导入后**连接默认关闭、例行任务默认暂停** —— 这是刻意的安全设计。

**方式二：先配引擎再导入**

三款模型都不是 claude/codex/grok CLI，需要用 `openai-compat` 驱动接入。
把 `../../config/config.json` 里的 `instances` 合并进 `~/.openmausbot/config.json`，填上你的 API Key，重启应用。
然后在每个 Bot 的模型选择器里按下表绑定：

| Bot | 引擎实例 | 模型 ID |
|-----|----------|---------|
| 墨衡 | DeepSeek V4 | `deepseek-v4-pro`（开思考模式） |
| 博闻 | DeepSeek V4 | `deepseek-v4-pro` |
| 砺锋 | MiniMax M3 | `MiniMax-M3` |
| 明眸 | Hy4 | `hy4` |
| 守拙 | MiniMax M3 · Batch | 批量实例（成本优先） |

## 三个 API Key 从哪来

| 引擎 | 端点 | Key 来源 |
|------|------|----------|
| DeepSeek V4 | `https://api.deepseek.com/v1` | platform.deepseek.com |
| MiniMax M3 | `https://api.minimaxi.com/v1`（国内）/ `https://api.minimax.io/v1`（海外） | platform.minimaxi.com |
| Hy4 | `https://api.hunyuan.cloud.tencent.com/v1` | 腾讯云 TokenHub / MaaS 控制台，访问范围要勾选 hy4 |

## 目录结构

```
triad-lab/
  team.md                  队伍定义（BotMRR Markdown v2）
  README.md                本文件
  skills/
    task-routing/          任务路由：归类 → 写完成标准 → 分派 → 三段式收口
    metric-definition/     指标口径定义：分子分母、时间窗、版本与生效日期
    evidence-review/       证据复核：口径核对 + 统计陷阱排查 + 可复现性
    ship-check/            分析交付检查：数据/口径/复现/一致性体检
    ui-audit/              图表与报告走查：视觉正确性 + 标注 + 数字一致性
```

> 官方规范要求团队文件夹里**除 `team.md` / `bot.md` / `skills/` / `avatars/` / `README.md` 外不得有其他文件**
> （`team.mausteam.json` 是 CI 的构建产物，规范明确写了 "Contributors never edit those files"）。
> 因此旧版客户端需要的兼容清单放在 `../../compat/team.mausteam.json`，
> 用旧版客户端导入时把它复制进本文件夹即可；新版客户端不需要它。

## 工作目录约定

```
workspace/
  metrics/     指标口径文档（metric-definition 的产出，全队共用一份）
  research/    博闻的调研结论与证据
  code/        砺锋的取数与清洗脚本
  out/         分析结果（CSV / 表）
  audit/       明眸的图表走查报告
  review/      守拙的复核清单
```

> `metrics/` 是这套方法的核心：**口径先于计算**，所有计算都引用同一个口径文档。

## 六条规矩

1. **口径先于计算** —— 砺锋动手前，口径文档必须已在 `metrics/` 下写好。
2. **结论必须落盘** —— 写在聊天记录里的结论不算交付，换人接手就断了。
3. **每个产物附重跑命令** —— 不能一键重跑的分析不算交付。
4. **交接必须点名 + 给路径** —— 不允许两个成员都以为对方在收尾。
5. **数字、图表、正文三者一致** —— 不一致一律算阻断项。
6. **不可逆动作一律问人** —— 发送、删除、付费、发布、修改生产环境。

## 例行任务（导入后默认暂停，需手动启用）

| 任务 | 频率 | 承接人 |
|------|------|--------|
| 周度数据质量巡检 | 周一 08:30 | 守拙 |
| 夜间数据管道检查 | 每天 19:00 | 砺锋 |
| 发布前图表与报告走查 | 周五 20:00 | 明眸 |

## 参考

引擎能力数据来源：DeepSeek 官方公告 · MiniMax-M2/M3 官方页 · 腾讯混元 Hy4 发布资料 · xAI Grok Bot 文档
