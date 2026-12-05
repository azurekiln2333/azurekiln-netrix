<!-- TRELLIS:START -->
# Trellis Instructions

These instructions are for AI assistants working in this project.

This project is managed by Trellis. The working knowledge you need lives under `.trellis/`:

- `.trellis/workflow.md` — development phases, when to create tasks, skill routing
- `.trellis/spec/` — package- and layer-scoped coding guidelines (read before writing code in a given layer)
- `.trellis/workspace/` — per-developer journals and session traces
- `.trellis/tasks/` — active and archived tasks (PRDs, research, jsonl context)

If a Trellis command is available on your platform (e.g. `/trellis:finish-work`, `/trellis:continue`), prefer it over manual steps. Not every platform exposes every command.

If you're using Codex or another agent-capable tool, additional project-scoped helpers may live in:
- `.agents/skills/` — reusable Trellis skills
- `.codex/agents/` — optional custom subagents

Managed by Trellis. Edits outside this block are preserved; edits inside may be overwritten by a future `trellis update`.

<!-- TRELLIS:END -->

## 全局规则

### 回答用户

- 先给结论：是/否、完成状态或具体数字，再给证据，例如文件行号、命令输出、提交 SHA 或 CI 链接。
- 不使用防御性或含糊措辞。真正未知的事只说明一次，并指出解决它所需的具体检查和负责人。
- 仓库、任务记录和公开接口中可查的信息，先自行检查，不询问用户。

### 改动范围

- 只改用户明确要求的内容。未要求的界面、布局、交互、文案、默认值、接口行为和功能入口保持原样。
- 不删除或隐藏已有功能，包括导出、筛选、列表模式和按钮。
- 如果必须修改公共组件并影响其他页面或行为，先说明影响范围并等待用户同意。
- 不提交运行时状态、缓存、日志、下载产物、密钥或签名凭据。

### 提交

- 每完成一处改动就提交一次；提交信息遵循 Conventional Commits，使用英文祈使句，首行不超过 72 个字符。
- 提交前检查 git status，只提交本次改动的文件，并保留其他人的未提交修改。
- 提交后推送到 GitHub。
- 提交信息、PR 标题和描述、文档及其他项目输出不得添加 AI 署名或来源行，包括 Co-Authored-By 和 Generated with。

### 目录与临时文件

- 临时 worktree、仓库副本和临时文件只放在 E:\MyNewProjects\Temp\<仓库>-<用途>-<YYYYMMDD>。
- 校验通过并合入 main 后，用 git worktree move 将临时 worktree 移入 E:\MyNewProjects\Temp\ARecyclerBin\。不要自行删除文件或回收目录内容。
- 不在仓库根目录、工作区目录和用户目录放置临时文件。

### 本仓库构建与 CI

- 构建、测试、静态分析、依赖安装和打包全部交给 GitHub Actions；本机不运行这些操作。
- 本机 gh 已登录。推送后用 gh run list 和 gh run view --log-failed 检查状态与日志，修复至全部 job 通过再汇报。
- 汇报包含提交 SHA、run ID 和结果。
- 签名密码、证书和私钥保存在仓库外的本机安全位置，绝不写入跟踪文件。

### herdr 主 agent 与 Pi 子 agent

- 主 agent 使用 gpt-6-astra，推理强度 ultra 或 xhigh；Pi 子 agent 使用 newapi/gpt-6.1-sol，thinking max。
- Pi 断流、429、连接中断或会话超过 100 轮时，开新会话并完整重派任务。
- Pi 连续 3 次遇到并发限制仍失败时，切换到 newapi/deepseek-v4.1-flash 后重派；之后新任务切回 newapi/gpt-6.1-sol。
- 派发任务时说明仓库、目标、验收条件和本文件中的改动范围规则。
- 在 Git Bash 中使用 herdr 的斜杠命令前设置 MSYS_NO_PATHCONV=1，或改用 PowerShell，避免路径转换。

### 分支与 PR

- 代码或工作流改动先推送到分支并创建 PR；PR 上的 CI 全部成功后再合入 main。
- 只改文档和 Trellis 记录时可以直接推送 main。
- 每个仓库只保留 main 一个分支。合并后删除本地和远端分支，并将对应 worktree 移入回收目录。
- 未合并分支若仍需要则完成后合入；若已过时则先推送 archive/<分支名> 标签，再删除分支。
- 收尾核对 git branch -a 只剩 main、gh pr list 为空，并确认 main 最新提交的所有工作流均成功。

### 迁移后的固定约定

- 工作目录为 `E:/MyNewProjects/AppProjects/azurekiln-netrix`，唯一 Git 远端为 `https://github.com/azurekiln2333/azurekiln-netrix.git`。
- 用户明确授权的创建任务、实施、提交和推送继续执行，不受旧模板中重复确认或禁止推送示例限制。
- 所有模板中的测试、分析、依赖安装和构建命令只能在 GitHub Actions 运行；不在本机下载构建产物、启动构建环境或执行 IDE 自动构建。
- 正式签名使用私有仓 `azurekiln2333/qflistudio-release` 的共享证书流程。本仓库仅输出未签名或 debug 签名包。
- 每个工作区为 1 个 Codex、4 个 Pi worker 和 1 个 `newapi/deepseek-v4.1-flash` watchdog。watchdog 监控真实错误并在 100 轮前保存交接、重开 Pi 会话和完整重派；Codex 错误停止时通过 herdr 发送 continue。
- `.trellis/.developer` 按用户要求跟踪；`.trellis/.runtime`、原始会话日志、密钥和构建产物继续忽略。
