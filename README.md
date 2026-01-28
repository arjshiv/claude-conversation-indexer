# Claude Conversation Indexer

Hook system for saving Claude Code conversations to enable semantic search via `qmd` or `rg`.

> **Note:** This project is not yet tested. Use at your own risk.

## What It Does

- **Hooks**: Automatically save conversations before compaction and periodically during sessions
- **Skills**: `/search-conversations` and `/list-conversations` commands for Claude
- **Search**: Semantic search via qmd, with ripgrep fallback
- **Output**: Markdown + JSONL files in `.claude/conversation-index/`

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

## Skills

After installation, you can use these commands in Claude:

```
/search-conversations <query>   # Search past conversations
/list-conversations             # List indexed conversations
```

## CLI Search

```bash
~/.claude/bin/claude-search "your query"
~/.claude/bin/claude-conversations
```

Uses (in order of priority):
1. `qmd` - Semantic search (if installed)
2. `rg` - Ripgrep text search
3. `grep` - Basic search (fallback)

## Install qmd (Recommended)

qmd provides semantic search - much better than text matching for finding relevant context.

```bash
# Install bun (if needed)
curl -fsSL https://bun.sh/install | bash

# Install qmd
bun install -g https://github.com/tobi/qmd
```

The installer will prompt to install qmd if bun is available.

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
├── skills/
│   ├── search-conversations/
│   │   └── SKILL.md
│   └── list-conversations/
│       └── SKILL.md
├── conversation-index/
│   ├── conv-*.md
│   └── conv-*.jsonl
└── settings.json
```

## License

MIT
