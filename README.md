# Claude Conversation Indexer

Hook system for saving Claude Code conversations to enable semantic search via `qmd` or `rg`.

> **Note:** This project is not yet tested. Use at your own risk.

## What It Does

- **PreCompact hook**: Saves conversation when context is filling up (before compaction)
- **Stop hook**: Saves periodically after Claude responses (every 5 responses)
- **Output**: Markdown + JSONL files for semantic search

## Install

```bash
./install.sh
```

Auto-detects project vs global by looking for markers (in priority order):
1. AI/IDE markers: `.claude`, `CLAUDE.md`, `agents.md`, `.cursor`, `.copilot`, `.aider`
2. General project markers: `.git`, `package.json`, `pyproject.toml`, `Cargo.toml`, etc.

If found, installs to project `.claude/`. Otherwise installs globally to `~/.claude/`.

### Force a specific mode

```bash
./install.sh --global              # Force global (~/.claude/)
./install.sh --project             # Force project (cwd)
./install.sh --project ~/my-proj   # Force project (specific path)
```

## Search

```bash
~/.claude/bin/claude-search "your query"
```

Uses (in order of priority):
1. `qmd` - Semantic search (if installed)
2. `rg` - Ripgrep text search
3. `grep` - Basic search (fallback)

## List Conversations

```bash
~/.claude/bin/claude-conversations
```

## Uninstall

```bash
./uninstall.sh           # Global
./uninstall.sh --project # Project
```

## File Structure

After install:

```
~/.claude/  (or .claude/ in project)
├── bin/
│   ├── claude-search
│   └── claude-conversations
├── hooks/
│   └── save-conversation.py
├── conversation-index/
│   ├── conv-*.md
│   └── conv-*.jsonl
└── settings.json
```

## License

MIT
