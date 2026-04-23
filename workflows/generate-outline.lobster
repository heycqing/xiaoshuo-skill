# ~/.openclaw/workspace/workflows/generate-outline.lobster
name: generate-outline
description: 强制执行大纲生成+审核，不可跳步
steps:
  # Step 1：读取基础文件
  - id: load_base
    run: openclaw.invoke --tool read_files --args-json '{
      "files": [
        "story/worldview.md",
        "story/characters.md",
        "MEMORY.md"
      ]
    }'
    on_error: stop

  # Step 2：生成卷级结构
  - id: volume_structure
    pipeline: llm_task.invoke
      --skill outline_generate_skill
      --prompt "任务1：卷级结构\n基础文件：$load_base.stdout\n故事方向：$USER_INPUT"
    on_error: stop

  # Step 3：确认卷级结构 gate
  - id: confirm_volumes
    approval:
      required: true
      prompt: "卷级结构如下，确认后展开各卷章节？\n$volume_structure.stdout"

  # Step 4：展开第一卷（20章一批）
  - id: vol1_chapters
    pipeline: llm_task.invoke
      --skill outline_generate_skill
      --prompt "任务2：展开第一卷章节\n卷级结构：$volume_structure.stdout\n每批只生成20章"
    when: $confirm_volumes.approved
    on_error: stop

  # Step 5：审核第一卷
  - id: review_vol1
    pipeline: llm_task.invoke
      --skill outline_review_skill
      --prompt "待审核大纲：$vol1_chapters.stdout\n禁令：$load_base.stdout"
    on_error: stop

  # Step 6：审核结果 gate
  - id: review_gate
    approval:
      required: true
      prompt: "审核结果：$review_vol1.stdout\nPASS则写入，有问题则修正后再确认"

  # Step 7：写入大纲文件
  - id: save_outline
    run: openclaw.invoke --tool write_file
      --args-json '{
        "path": "story/outline_vol1.md",
        "content": "$vol1_chapters.stdout"
      }'
    when: $review_gate.approved
    on_error: stop