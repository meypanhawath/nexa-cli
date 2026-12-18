# Nexa CLI

Local-first agentic AI & RAG terminal assistant.

- **General chat** in 1 fast call with multi-turn conversation history
- **Automatic web search with citations** (Tavily) when asked about live facts or when unsure
- **Strict document grounding** — attach any file with `@file.md` (or `/attach <path>`) to answer strictly from that document with `[n]` line citations, or `/upload <path>` into your persistent knowledge base
- **Works with local Ollama (free & private) or any OpenAI-compatible API** (OpenRouter, Groq, OpenAI)

## Install (Linux & macOS)

```bash
curl -fsSL https://raw.githubusercontent.com/meypanhawath/nexa-cli/main/install.sh | bash
```

If `uv` or Python 3.12 is not installed yet, the installer sets them up automatically. If you already have `uv`, it skips that step and installs straight into `~/.local/share/nexa`.

## Quick Start

```bash
nexa
```

On first launch, Nexa walks you through choosing **Local Ollama** (default `qwen3.5:2b` + `nomic-embed-text`) or an **OpenAI-compatible API key**, plus an optional free Tavily key for web search.

Re-run configuration anytime:

```bash
nexa setup
```

## Everyday Usage

Inside `nexa`:

- Ask normal questions directly (`What is a Python decorator?`)
- Attach a local document strictly for one question (`@README.md summarize the setup steps`)
- Type `/thought` to expand the reasoning & retrieval trace of the last answer
- Type `/upload notes.md` to index a Markdown/text file into your local knowledge base
- Type `/help` to see all slash commands (`/mode`, `/web`, `/docs`, `/runs`, `/memory`, `/doctor`, `/new`, `/exit`)

## Upgrade

Re-run the same installer command—your `.env`, `data/`, and `storage/` are preserved:

```bash
curl -fsSL https://raw.githubusercontent.com/meypanhawath/nexa-cli/main/install.sh | bash
```

## Uninstall

```bash
rm -rf ~/.local/share/nexa ~/.local/bin/nexa ~/.local/state/nexa
```
