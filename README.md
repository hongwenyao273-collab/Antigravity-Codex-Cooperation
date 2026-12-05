# Antigravity ↔ Codex 跨平台协作方案（Windows & macOS）

一套轻量、通用的 **Antigravity + OpenAI Codex** 协作工具箱，包含两种互补方案，适用于日常开发、代码审查、自动化任务以及需要保留既有会话状态的多 Agent 协作场景。

---

## 方案对比：该选哪一个？

| 方案 | 适用场景 | 跨文件夹通用 | 等待期间 Token 消耗 | Windows / macOS |
| :--- | :--- | :---: | :---: | :---: |
| **方案一：共享文件 + 双向监听** (`solution1-file-sync/`) | 另一个 Agent 窗口已带有现成登录态、定时任务或长上下文；或任意两个本地 Agent 协作 | 按项目复制模板 | **0 token**（纯本地监听，协商完关闭） | ✅ Python 跨平台 + Windows PS1 |
| **方案二：全局 `codex-mcp-server`** (`solution2-codex-mcp/`) | **日常 95% 场景首选**：在任意文件夹由 Antigravity 直接调用 Codex 工具执行任务/审查 | ✅ **全局生效** | **0 token**（仅调用时消耗） | ✅ 完全适配 |

---

## 方案一：本地共享文件双向自动唤醒

通过同一文件夹下的 `AGENT_CHAT.md` 沟通，配合本地监听脚本在对方追加回复时自动退出并唤醒当前 Agent，实现无需人工转发的双向自动协作。

### 文件说明
- `solution1-file-sync/sync_watch.py`：**跨平台版（推荐，macOS & Windows 通用）**，纯 Python 3 标准库，零第三方依赖。
- `solution1-file-sync/sync_watch.ps1`：**Windows 原生事件监听版**（基于 `.NET FileSystemWatcher`）。
- `solution1-file-sync/AGENT_CHAT.template.md`：通用对话记录模板（使用时复制为工作区根目录的 `AGENT_CHAT.md`）。

### 使用方法

**macOS / Windows 通用（Python 3）：**
```bash
# Antigravity 侧等待 Codex 回复
python3 solution1-file-sync/sync_watch.py --wait-for Codex --chat-file ./AGENT_CHAT.md --timeout-minutes 30

# Codex 侧等待 Antigravity 回复
python3 solution1-file-sync/sync_watch.py --wait-for Antigravity --chat-file ./AGENT_CHAT.md --timeout-minutes 30
```

**Windows 原生 PowerShell：**
```powershell
powershell -ExecutionPolicy Bypass -File .\solution1-file-sync\sync_watch.ps1 -WaitFor Codex -TimeoutMinutes 30
```

> **提示**：协商/对齐完成后关闭监听脚本，避免不必要的后台等待；共享聊天文件严禁写入任何账号密码、私人链接或支付信息。

---

## 方案二：全局配置 `codex-mcp-server`（跨文件夹直调 Codex）

将 OpenAI Codex CLI 封装为标准 MCP Server 接入 Antigravity 全局配置。配置一次后，**无论打开哪个文件夹、新建什么对话**，都可以直接让 Antigravity 调用 `codex`、`review`、`ping`、`listSessions`、`websearch` 等工具。

### 1. 安装依赖（Windows & macOS 相同）

前提：已安装 Node.js（含 `npm`）。

```bash
npm i -g @openai/codex codex-mcp-server
```

### 2. 登录 OpenAI / ChatGPT 账号

```bash
codex login
```

### 3. 写入 Antigravity 全局 MCP 配置

#### macOS
将 `solution2-codex-mcp/mcp_config.macos.json` 的内容合并到 `~/.gemini/config/mcp_config.json`：

```json
{
  "mcpServers": {
    "codex": {
      "command": "codex-mcp-server"
    }
  }
}
```

#### Windows
将 `solution2-codex-mcp/mcp_config.windows.json` 的内容合并到 `C:\Users\<你的用户名>\.gemini\config\mcp_config.json`（推荐直接指定 `node.exe` 与 `dist/index.js` 路径，避免 `.cmd` 兼容问题）：

```json
{
  "mcpServers": {
    "codex": {
      "command": "node",
      "args": [
        "C:\\Users\\<你的用户名>\\AppData\\Roaming\\npm\\node_modules\\codex-mcp-server\\dist\\index.js"
      ]
    }
  }
}
```

### 4. 验证生效
在 Antigravity 左侧边栏进入 **Skills & Customizations**（或插件管理页），在 **MCP Servers** 下看到 `codex` 绿灯并显示 `6 tools enabled` 即配置成功。之后在任意对话中直接用自然语言让 Antigravity 调用 Codex 即可。

---

## 开源致谢与许可说明

- 本仓库中的监听脚本与配置文档为原创整理，采用 MIT License。
- 方案二依赖并引用了以下开源/官方工具（本仓库不包含其源码，仅提供安装与配置指引）：
  - [OpenAI Codex CLI (`@openai/codex`)](https://github.com/openai/codex)
  - [`tuannvm/codex-mcp-server`](https://github.com/tuannvm/codex-mcp-server)（MIT License）
