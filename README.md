# Nexa CLI

Local-first agentic AI & RAG terminal assistant.

- **General chat** in 1 fast call with multi-turn conversation history
- **Automatic web search with citations** (Tavily) when asked about live facts or when unsure
- **Strict document grounding** — attach any file with `@file.md` (or `/attach <path>`) to answer strictly from that document with `[n]` line citations, or `/upload <path>` into your persistent knowledge base
- **Works with local Ollama (free & private) or any OpenAI-compatible API** (OpenRouter, Groq, OpenAI)

## Install

### Linux & macOS
```bash
curl -fsSL https://raw.githubusercontent.com/meypanhawath/nexa-cli/main/install.sh | bash
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/meypanhawath/nexa-cli/main/install.ps1 | iex
```

If `uv` or Python 3.12 is not installed yet, the installer sets them up automatically.

## Quick Start

```bash
nexa
```

On first launch, Nexa asks for your **Access Token** (for zero-setup Nexa Cloud with Groq, Gemini, Cloudflare Workers AI, and proxied web search). Press Enter blank to configure **Local Ollama** or a custom **OpenAI-compatible API** instead.

## Everyday Usage

Inside `nexa`:

- Type **`/`** to open the live command menu (`↑`/`↓` to navigate, `Enter` to select)
- **`/model`** — switch between Auto failover, Groq, Gemini, and Cloudflare Workers AI with arrow keys
- **`/effort`** — choose `low`, `medium`, `high`, or `max` output & reasoning effort
- **`/usage`** — inspect session token usage and your daily Cloud Proxy quota
- **`/login`** — switch your access token or backend anytime
- Attach a local document strictly for one question (`@README.md summarize the setup steps`)
- Type `/upload notes.md` to index a Markdown/text file into your local knowledge base

## Upgrade

Re-run the same installer command—your `.env`, `data/`, and `storage/` are preserved.

## Uninstall

**Linux & macOS:**
```bash
rm -rf ~/.local/share/nexa ~/.local/bin/nexa ~/.local/state/nexa
```

**Windows (PowerShell):**
```powershell
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\nexa"
```
