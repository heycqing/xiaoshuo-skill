# ~/.openclaw/workspace/workflows/write-chapter.lobster
name: write-chapter
description: 强制执行完整写章流程，不可跳步
steps:
  # Step 1：读取必要文件（加入 character_log）
  - id: load_context
    run: openclaw.invoke --tool read_files --args-json '{
      "files": [
        "story/outline_vol1.md",
        "story/chapter_log.md",
        "story/character_log.md",
        "story/characters.md",
        "MEMORY.md"
      ]
    }'
    on_error: stop

  # Step 2：弧结构设计
  - id: arc_design
    pipeline: llm_task.invoke
      --skill arc_design_skill
      --prompt "根据以下文件内容设计本章弧结构：$load_context.stdout"
    on_error: stop

  # Step 3：节奏单元1
  - id: arc_unit_1
    pipeline: llm_task.invoke
      --skill arc_unit_skill
      --prompt "单元位置：单元1（建立危机）\n弧结构：$arc_design.stdout"
    on_error: stop

  # Step 4：节奏单元2
  - id: arc_unit_2
    pipeline: llm_task.invoke
      --skill arc_unit_skill
      --prompt "单元位置：单元2（危机激化）\n弧结构：$arc_design.stdout\n单元1：$arc_unit_1.stdout"
    on_error: stop

  # Step 5：节奏单元3
  - id: arc_unit_3
    pipeline: llm_task.invoke
      --skill arc_unit_skill
      --prompt "单元位置：单元3（阶段解决）\n弧结构：$arc_design.stdout\n单元2：$arc_unit_2.stdout"
    on_error: stop

  # Step 6：正式写作（三轮）
  - id: writing
    pipeline: llm_task.invoke
      --skill writing_skill
      --prompt "弧结构：$arc_design.stdout\n节奏单元：$arc_unit_1.stdout\n$arc_unit_2.stdout\n$arc_unit_3.stdout\n上下文：$load_context.stdout"
    on_error: stop

  # Step 7：强制字数检查 gate
  - id: check_wordcount
    approval:
      required: true
      prompt: "writing_skill 输出如下，确认字数已达1500字以上再继续润色？\n$writing.stdout"

  # Step 8：润色
  - id: polish
    pipeline: llm_task.invoke
      --skill polish_skill
      --prompt "$writing.stdout"
    when: $check_wordcount.approved
    on_error: stop

  # Step 9：审核
  - id: review
    pipeline: llm_task.invoke
      --skill review_skill
      --prompt "章节正文：$polish.stdout\n上下文：$load_context.stdout"
    on_error: stop

  # Step 10：审核结果 gate
  - id: review_gate
    approval:
      required: true
      prompt: "审核报告：$review.stdout\n🔴红色问题需要主编决策，🟡黄色问题自动修复，确认？"

  # Step 11：写入文件
  - id: save_chapter
    run: openclaw.invoke --tool write_file
      --args-json '{
        "path": "story/chapters/第$CHAPTER_NUM章_$CHAPTER_TITLE.md",
        "content": "$polish.stdout"
      }'
    when: $review_gate.approved
    on_error: stop

  # Step 12：更新 chapter_log
  - id: update_log
    pipeline: llm_task.invoke
      --prompt "根据以下正文，按 chapter_log 格式生成本章记录并追加写入 story/chapter_log.md：$polish.stdout"
    when: $review_gate.approved
    on_error: stop
  
  # Step 13：更新 character_log
  - id: update_character_log
    pipeline: llm_task.invoke
      --prompt "根据以下正文，更新 story/character_log.md。
      只记录本章实际出场的人物，格式如下：

      ## 第$CHAPTER_NUM章 $CHAPTER_TITLE

      | 人物 | 当前位置 | 当前状态 | 本章关键变化 |
      |------|---------|---------|------------|
      | 林溪 | XXX | XXX | XXX |

      规则：
      - 当前位置：本章结束时人物所在的具体地点
      - 当前状态：体力/情绪/伤病情况一句话
      - 本章关键变化：有变化填变化，无变化填"无"
      - 未出场人物不写
      - 追加写入，不删除历史记录

      正文：$polish.stdout"
    when: $review_gate.approved
    on_error: stop