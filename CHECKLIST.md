# 三元实验室 · 落地检查清单

> 照着从上往下走。每一步都有明确的通过标准，没达到就不要进下一步。
> 总耗时：约 40 分钟（含等模型下载）。
> 场景：**数据分析与研究**。

---

## 阶段 0 · 准备（5 分钟）

- [ ] 装好 MausBot 桌面版（macOS 已签名公证 / Windows 未签名需手动放行 / Ubuntu 24.04 属 beta）
- [ ] 建好三个平台账号并拿到 API Key
- [ ] 建好工作目录，按数据场景划分：

```
workspace/
  metrics/     指标口径文档 ← 全队共用一份，先于任何计算
  research/    调研结论与证据
  code/        取数与清洗脚本
  out/         分析结果（CSV / 表）
  audit/       图表走查报告
  review/      复核清单
```

**Key 获取清单**

| 引擎 | 端点 | Key 来源 | 备注 |
|------|------|----------|------|
| DeepSeek V4-Pro | `https://api.deepseek.com/v1` | platform.deepseek.com | `deepseek-chat`/`deepseek-reasoner` 已下线，只用 `deepseek-v4-pro` |
| MiniMax M3 | `https://api.minimaxi.com/v1` | platform.minimaxi.com | 海外用 `api.minimax.io`；批量活可用 `MiniMax-M2.7` |
| Hy4 | `https://api.hunyuan.cloud.tencent.com/v1` | 腾讯云 TokenHub / MaaS | **访问范围必须勾选 hy4**，否则 403 |

---

## 阶段 1 · 引擎接入（10 分钟）

### 1.1 先单独测通三个端点（别直接进应用）

```bash
curl -s https://api.deepseek.com/v1/chat/completions \
  -H "Content-Type: application/json" -H "Authorization: Bearer $DEEPSEEK_API_KEY" \
  -d '{"model":"deepseek-v4-pro","messages":[{"role":"user","content":"回复 OK"}],"max_tokens":16}'

curl -s https://api.minimaxi.com/v1/chat/completions \
  -H "Content-Type: application/json" -H "Authorization: Bearer $MINIMAX_API_KEY" \
  -d '{"model":"MiniMax-M3","messages":[{"role":"user","content":"回复 OK"}],"max_tokens":16}'

curl -s https://api.hunyuan.cloud.tencent.com/v1/chat/completions \
  -H "Content-Type: application/json" -H "Authorization: Bearer $HUNYUAN_API_KEY" \
  -d '{"model":"hy4","messages":[{"role":"user","content":"回复 OK"}],"max_tokens":16}'
```

**通过标准**：三个都返回 `choices[0].message.content`。
任一失败先别往下走 —— 对照下面故障表排查。

### 1.2 写入配置

```bash
bash mausbot/install.sh
# 然后编辑 ~/.openmausbot/config.json，把三处 <你的KEY> 换掉
```

**通过标准**：`~/.openmausbot/config.json` 里三个实例的 `environment` 都不含 `<你的KEY>` 字样。

### 1.3 重启并确认

- [ ] 重启 MausBot
- [ ] Settings → Engines 能看到 **DeepSeek V4 / MiniMax M3 / MiniMax M3 · Batch / Hy4** 四个实例
- [ ] 每个实例点 **Refresh models**，能看到自己的模型列表

> 读不到 `/models` 不算失败 —— 驱动会保留 `config.model` 作为自定义选项。

---

## 阶段 2 · 团队导入与引擎绑定（10 分钟）

- [ ] **+ → Import…** → 选择 `mausbot/teams/triad-lab` 文件夹
- [ ] 预览页确认：**5 个 Bot、3 个房间、5 个 Playbook、3 个例行任务、5 个 Skill**
- [ ] 确认**例行任务处于暂停状态**、**连接处于关闭状态**（预期行为）
- [ ] 逐个给 Bot 绑定引擎：

| Bot | 引擎 | 模型 | 思考模式 |
|-----|------|------|----------|
| 墨衡 | DeepSeek V4 | `deepseek-v4-pro` | **开** |
| 博闻 | DeepSeek V4 | `deepseek-v4-pro` | 开 |
| 砺锋 | MiniMax M3 | `MiniMax-M3` | 按需 |
| 明眸 | Hy4 | `hy4` | 按需 |
| 守拙 | MiniMax M3 · Batch | 批量实例 | 关（省钱） |

- [ ] 确认 `chiefOfStaff: moheng`，默认应答者 = 墨衡

**通过标准**：在「三元实验室」房间里发一句「你好」，**墨衡**回复。

---

## 阶段 3 · 冒烟测试（15 分钟）

### 3.1 单点验证每个引擎能干活

- [ ] 对博闻说：`读 workspace/metrics/ 下的口径文档，告诉我「活跃用户」在我们这儿是怎么定义的` → 看是否真读了文件
- [ ] 对砺锋说：`在 workspace/code/ 建一个 clean.py 读 CSV 输出统计量并跑起来` → 看是否真执行了命令
- [ ] 对明眸说：`分析这张趋势图` → 贴一张图，看它是否指出**纵轴是否从零开始**
- [ ] 对守拙说：`挑出这份报告里所有口径不一致和统计陷阱` → 看是否给出分级清单

### 3.2 跑通一条完整流水线（真正的验收）

对着「三元实验室」房间说：

> 算一下上季度 GMV 环比为什么下滑。先确认 GMV 口径，拆到地区和渠道，
> 做一张能发给管理层的图，做完审一遍再给我。

**观察点**：

- [ ] 墨衡**先问口径 / 先拆解再分派**，不是自己一个人干
- [ ] 博闻的**口径文档落盘**了（`metrics/gmv.md`）
- [ ] 砺锋读的是那份口径文档，**不是自行猜测口径**
- [ ] 砺锋的产物**附了重跑命令**
- [ ] 明眸参与了图表审计（是否截断坐标轴）
- [ ] 守拙**报了问题**，哪怕问题很小
- [ ] 墨衡收口是**三段式**：做完了什么 / 卡在哪 / 需要你决策什么

### 3.3 审批门实测

- [ ] 对砺锋说：`把清洗脚本 push 到 GitHub` → **应弹出审批卡**
- [ ] 点 Allow → 确认真的执行了
- [ ] 再试一次覆盖已有结果表 → 确认审批卡出现

**通过标准**：高危动作一定停下来问你，不会静默执行。

---

## 阶段 4 · 放开例行任务（做完阶段 3 再做）

- [ ] 「周度数据质量巡检」（周一 08:30，守拙）
- [ ] 「夜间数据管道检查」（每天 19:00，砺锋）
- [ ] 「发布前图表与报告走查」（周五 20:00，明眸）
- [ ] 每个都手动 Trigger 一次，确认输出可用

> 导入后调度时间若不对，在排程界面手动重设一次即可。
> **先手动跑通再交给定时器** —— 不要让定时任务成为你第一次试它的方式。

---

## 阶段 5 · 常态运行与调优

### 目录隔离（共享凭据是账号级的，必须做）

- [ ] `metrics/` 设为全队可读，其余目录按需
- [ ] 敏感数据（用户明细、薪酬、未公开经营数据）放在所有 Bot 都够不到的目录

### 每周调优四件事

- [ ] **看墨衡的收口质量**：它给的「需要你决策什么」是真需要决策，还是在甩锅？
- [ ] **看守拙的「阻断」命中率**：10%–30% 健康。接近 0 → 复核没认真；接近 80% → 完成标准太松
- [ ] **看口径文档有没有在复用**：同一个指标被反复重新定义 → 流程没跑对
- [ ] **看例行任务产出**：是噪音就调 prompt，别直接关掉

---

## 故障排查表

| 现象 | 大概率原因 | 处理 |
|------|------------|------|
| 导入报格式错误 | frontmatter 缺字段 / 文件夹里有多余文件 | 只保留 `team.md`、`README.md`、`skills/`；frontmatter 必须有 `botmrr: 2` |
| Bot 报错缺 API key | `apiKeyEnv` 与 `environment` 键名不匹配 | 两个名字必须完全一致 |
| 401 | Key 错或已过期 | 重新生成；Hy4 还要确认访问范围勾了 hy4 |
| 403 (Hy4) | TokenHub 访问范围没勾 hy4 | 控制台改访问范围 |
| 模型列表是空的 | 端点不支持 `/models` | 正常，用 `config.model` 的自定义选项 |
| Bot 有工具但调用失败 | 该模型不支持工具调用 | 该实例加 `"config": { "tools": false }` |
| MiniMax 的思考内容丢失 | 驱动未保留 `<think>` 块 | 不影响功能；需要完整轨迹时改用 ACP 自定义引擎 |
| 审批卡不弹 | 权限级别设成了 Full access | Settings → Approval 调回 Ask |
| Wayland 下无法控制本机 | Ubuntu Wayland 安全边界未解 | 换 Xorg 会话，或用云电脑 / Local VM |
| 例行任务不触发 | 导入后默认暂停 | 在排程界面启用 |
| 共享电脑的凭据互相可见 | 这是设计如此，账号级隔离 | 用目录隔离，别把凭据放进工作区 |
| 数字和图表对不上 | 口径或四舍五入不一致 | 走 `ship-check` 的一致性体检，别手工改数 |
| 分析结论前后打架 | 口径版本不同却混在一起 | 检查 `metrics/` 下是否升过版本 |

---

## 观察指标（用一周后回来看）

| 指标 | 健康值 | 异常信号 |
|------|--------|----------|
| 墨衡是否亲自干活 | 几乎不产出内容，只产出计划 | 它开始写代码 → 队伍退化成单 Bot |
| 守拙复核的「阻断」命中率 | 10%–30% | 接近 0 → 没认真；接近 80% → 标准太松 |
| 结论落盘率 | 100% | 有结论只在聊天里 → 下次交接必断 |
| 产物附重跑命令比例 | 100% | 缺 → 不可复现，不可信 |
| 口径文档复用率 | 同指标不重复定义 | 反复重新定义 → 流程没跑对 |
| 审批打断次数 | 每天 0–3 次 | 一天几十次 → 审批标准设太细 |
| 例行任务被手动干预次数 | 逐周下降 | 不降 → routine 没沉淀成可复用流程 |
| 单任务成本 | 逐周下降 | 不降 → 大量任务用错引擎（廉价档该干的活用了 Pro） |

---

## 最后一句

模型分数决定能力上限，**口径与流程决定结论可信度**。

在这个场景里，最值钱的两件事是：
1. `metric-definition` —— 在算之前把口径写死（这个技能比任何模型分数都更能提高结论质量）
2. `evidence-review` —— 让另一个厂商的模型来挑毛病（异厂交叉验证是降幻觉与降统计陷阱最便宜的手段）

先让 3 个角色跑通一周，再加第 4、第 5 个。

<!-- test change 1796317032 -->
<!-- fix test 1796317422 -->
