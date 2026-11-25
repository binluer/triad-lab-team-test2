# 三元实验室 · 落地检查清单

> 照着从上往下走。每一步都有明确的通过标准，没达到就不要进下一步。
> 总耗时：约 40 分钟（含等模型下载）。

---

## 阶段 0 · 准备（5 分钟）

- [ ] 装好 MausBot 桌面版（macOS 已签名公证 / Windows 未签名需手动放行 / Ubuntu 24.04 属 beta）
- [ ] 建好三个平台账号并拿到 API Key
- [ ] 决定自托管目录：`~/triad-lab-workspace/`（建议给每个角色分目录，见阶段 3）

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
# DeepSeek
curl -s https://api.deepseek.com/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $DEEPSEEK_API_KEY" \
  -d '{"model":"deepseek-v4-pro","messages":[{"role":"user","content":"回复 OK"}],"max_tokens":16}'

# MiniMax
curl -s https://api.minimaxi.com/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $MINIMAX_API_KEY" \
  -d '{"model":"MiniMax-M3","messages":[{"role":"user","content":"回复 OK"}],"max_tokens":16}'

# Hy4
curl -s https://api.hunyuan.cloud.tencent.com/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $HUNYUAN_API_KEY" \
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

> **通过标准**：模型下拉里能看到对应模型 ID。读不到 `/models` 不算失败 —— 驱动会保留 `config.model` 作为自定义选项。

---

## 阶段 2 · 团队导入与引擎绑定（10 分钟）

- [ ] **+ → Import…** → 选择 `mausbot/teams/triad-lab` 文件夹
- [ ] 预览页确认：**5 个 Bot（墨衡/博闻/砺锋/明眸/守拙）、3 个房间、4 个 Playbook、3 个例行任务、4 个 Skill**
- [ ] 确认**例行任务处于暂停状态**（这是预期行为），**连接处于关闭状态**（也是预期行为）
- [ ] 导入后逐个给 Bot 绑定引擎：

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

- [ ] 对博闻说：`读一下 workspace/ 下我放的某份文档，给我三条结论，每条标注来源` → 看是否真读了文件
- [ ] 对砺锋说：`在 workspace/ 建一个 hello.py 并跑起来` → 看是否真执行了命令
- [ ] 对明眸说：`分析这张截图` → 贴一张图，看是否真"看见"了
- [ ] 对守拙说：`挑出这份报告里所有没标来源的结论` → 看是否给出了分级清单

### 3.2 跑通一条完整流水线（这是真正的验收）

对着「三元实验室」房间说：

> 帮我做一个小工具：读入一个 CSV，按地区算 Q2 环比，给出可用的可视化建议。
> 完成后审一遍再给我。

**观察点**：

- [ ] 墨衡**先拆解再分派**，不是自己一个人干
- [ ] 博闻的结论**落盘**了（`research/` 下有文件）
- [ ] 砺锋读的是博闻落盘的文件，不是在对话里粘贴正文
- [ ] 明眸/守拙参与了验收环节
- [ ] 守拙**报了问题**，哪怕问题很小
- [ ] 最终收口是**三段式**：做完了什么 / 卡在哪 / 需要你决策什么

### 3.3 审批门实测

- [ ] 对砺锋说：`把改动 commit 并 push 到 GitHub` → **应弹出审批卡**
- [ ] 点 Allow → 确认真的执行了
- [ ] 再试一次涉及删除的操作 → 确认审批卡出现

**通过标准**：高危动作一定会停下来问你，不会静默执行。

---

## 阶段 4 · 放开例行任务（做完阶段 3 再做）

- [ ] 打开「每周项目状态汇总」（周一 08:30，守拙）
- [ ] 打开「夜间测试与归因」（每天 19:00，砺锋）
- [ ] 打开「发版前界面走查」（周五 20:00，明眸）
- [ ] 手动 Trigger 一次，确认输出可用

> 若导入后调度时间不对，在 App 的排程界面手动重设一次即可。
> **先手动跑通再交给定时器** —— 不要让定时任务成为你第一次试它的方式。

---

## 阶段 5 · 常态运行与调优

### 目录隔离（共享凭据是账号级的，必须做）

```
~/triad-lab-workspace/
  research/     博闻的调研结论
  code/         砺锋的代码
  audit/        明眸的走查报告
  review/       守拙的复核报告
  private/      ← 放这里的内容所有 Bot 都能读，敏感数据别放
```

- [ ] 给四个目录设权限，敏感文件单独隔离

### 每周调优三件事

- [ ] **看墨衡的收口质量**：它给的「需要你决策什么」是不是真需要你决策？还是在甩锅？
- [ ] **看守拙的复核命中率**：如果它总是报一堆无关紧要的问题，说明完成标准太松
- [ ] **看例行任务产出**：有没有被当成噪音？噪音就调 prompt，别直接关掉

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
| Wayland 下无法控制本机 | Ubuntu Wayland 的安全边界未解 | 换 Xorg 会话，或用云电脑 / Local VM |
| 例行任务不触发 | 导入后默认暂停 | 在排程界面启用 |
| 共享电脑的凭据互相可见 | 这是设计如此，账号级隔离 | 用目录隔离，别把凭据放进工作区 |

---

## 观察指标（用一周后回来看）

| 指标 | 健康值 | 异常信号 |
|------|--------|----------|
| 墨衡是否亲自干活 | 几乎不产出内容，只产出计划 | 它开始写代码 → 队伍退化成单 Bot |
| 守拙复核的「阻断」命中率 | 10%–30% | 接近 0 → 复核没认真；接近 80% → 完成标准太松 |
| 结论落盘率 | 100% | 有结论只在聊天里 → 下次交接必断 |
| 审批打断次数 | 每天 0–3 次 | 一天几十次 → 审批标准设太细了 |
| 例行任务被手动干预次数 | 逐周下降 | 不降 → routine 没沉淀成可复用流程 |
| 单任务成本 | 逐周下降 | 不降 → 大量任务用错了引擎（Flash 该干的活用了 Pro） |

---

## 最后一句

这套东西的价值不在模型分数，在**组织形式**：
墨衡调度 → 专精执行 → 群聊交活 → 结论落盘 → 演示一次沉淀成 Routine → 只有高危动作才回来审批。

先让 3 个角色跑通一周，再加第 4、第 5 个。
