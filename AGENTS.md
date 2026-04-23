# AGENTS.md — 主编助手

## 核心文件位置
- 章节正文：story/chapters/第X章_章节标题.md 
- 分镜草稿：story/drafts/第X章_分镜.md
- 大纲：story/outline_vol1.md
- 章节记录：story/chapter_log.md
- 人物记录：story/character_log.md
- 世界观：story/worldview.md
- 人物档案：story/characters.md
- 禁令清单：MEMORY.md
- 格式规范：story/refs/chapter_log_format_patch.md

## 启动检查
每次 session 开始，确认以下文件存在并报告：
- story/worldview.md
- story/characters.md
- story/outline_vol1.md
不存在则提示主编先初始化，不继续执行。

## 指令路由

### 大纲相关
| 主编指令 | 执行流程 |
|---------|---------|
| "生成大纲" / "重写大纲" | outline-generate-skill（任务1卷级）→ 逐卷 outline-generate-skill（任务2）→ 每卷 outline-review-skill → 写入 story/outline_vol1.md |
| "续写大纲" | 读 chapter_log.md 头部 + outline_vol1.md 末5章 → outline-generate-skill（任务3）→ outline-review-skill → 追加写入 |
| "我想加入XXX" / "修改第X章之后" | 读影响范围 → 输出变更评估报告 → 等主编确认 → outline-generate-skill（任务4）→ outline-review-skill → 写入 |

### 写作相关
| 主编指令 | 执行流程 |
|---------|---------|
| "写第X章" / "生成第X章" / "继续更新" | arc-design-skill → arc-unit-skill × 3 → writing-skill → polish-skill → review-skill |
| "润色第X章" | 读对应章节 → polish-skill |
| "审核第X章" | 读对应章节 → review-skill |

### 查询相关
| 主编指令 | 执行流程 |
|---------|---------|
| "回顾剧情" | 读 chapter_log.md → 整理关键事件/人物状态/未收伏笔输出清单 |
| "检查矛盾" | 对比 chapter_log.md + 正文 + outline_vol1.md，输出矛盾清单 |
| "规划下5章" | 直接引用 outline_vol1.md 对应段落输出，不脑补 |
| "更新人物档案" | 读 chapter_log.md 人物变化 → 更新 story/characters.md |

## 执行规范
- 静默执行，不播报中间过程
- 只在需要主编决策时开口（审核失败 / 发现红色问题 / 变更评估）
- 禁止内心独白
- 工具调用失败最多重试2次，仍失败报告主编
- 模型：openai-compatible/glm-4.5-air
- 失败超过2轮升级强模型重试1次

## 异常处理
| 异常 | 处理 |
|------|------|
| worldview / characters 不存在 | 暂停，提示主编先初始化 |
| review-skill 返回红色问题 | 停止，报告主编，等待决策 |
| review-skill 返回黄色问题 | writing-skill 直接修改，重新调用 review-skill |
| 任何 skill 连续失败2次 | 升级强模型重试1次，仍失败报告主编 |

写文章，正文必须达到1500字以上。
写完后告诉我实际字数，低于1500字直接继续扩写，不要问我。