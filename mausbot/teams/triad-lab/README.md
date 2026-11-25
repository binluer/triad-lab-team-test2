# 三元实验室 · Triad Lab

一支用三款互补国产开源模型编成的五角色 AI 队伍。

| 成员 | 引擎 | 定位 | 独门能力 |
|------|------|------|----------|
| **墨衡** | DeepSeek-V4-Pro | 总调度 | 1M 上下文装下全局，负责编排与验收 |
| **博闻** | DeepSeek-V4-Pro | 深度研究 | 世界知识最强开源模型，负责带出处的结论 |
| **砺锋** | MiniMax-M3 | 工程实现 | 长工具链不丢目标（SWE-bench 领先），负责动手 |
| **明眸** | Hy4 | 视觉与桌面自动化 | 唯一具备视觉理解 + Computer Use，负责看和操作界面 |
| **守拙** | MiniMax-M3 | 质量与风控 | 异厂交叉验证，负责挑毛病 |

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
  team.mausteam.json       旧版客户端兼容格式
  README.md                本文件
  skills/
    task-routing/SKILL.md  任务路由与收口
    evidence-review/SKILL.md  证据复核与问题分级
    ship-check/SKILL.md    交付前检查与回滚方案
    ui-audit/SKILL.md      界面走查
```

## 用起来的三条规矩

1. **结论必须落盘** —— 写在聊天记录里的结论不算交付，换人接手就断了。
2. **交接必须点名 + 给路径** —— 不允许两个成员都以为对方在收尾。
3. **不可逆动作一律问人** —— 发送、删除、付费、发布、修改生产环境。

## 参考

引擎能力数据来源：DeepSeek 官方公告 · MiniMax-M2/M3 官方页 · 腾讯混元 Hy4 发布资料 · xAI Grok Bot 文档
