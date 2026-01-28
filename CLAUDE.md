# Claude Conversation Indexer

Hook system for saving Claude Code conversations to enable semantic search.

## Install

```bash
./install.sh
```

**Auto-detects** project vs global by looking for markers (in priority order):
1. AI/IDE markers: `.claude`, `CLAUDE.md`, `agents.md`, `.cursor`, `.copilot`, `.aider`
2. General project markers: `.git`, `package.json`, `pyproject.toml`, `Cargo.toml`, etc.

If found, installs to project `.claude/`. Otherwise installs globally to `~/.claude/`.

**Force a specific mode:**
```bash
./install.sh --global              # Force global (~/.claude/)
./install.sh --project             # Force project (cwd)
./install.sh --project ~/my-proj   # Force project (specific path)
```

Then add to PATH (optional, for global installs):
```bash
echo 'export PATH="$HOME/.claude/bin:$PATH"' >> ~/.zshrc
```

## How It Works

1. **PreCompact hook (auto)**: Saves conversation when context is filling up (before compaction)
2. **Stop hook**: Saves periodically after Claude responses (every 5 responses)
3. **Output**: Markdown + JSONL files in `~/.claude/conversation-index/`

## Skills

After installation, use these commands in Claude:

```
/search-conversations <query>   # Search past conversations
/list-conversations             # List indexed conversations
```

## CLI Commands

```bash
~/.claude/bin/claude-search "how did we implement auth"
~/.claude/bin/claude-conversations
```

**Search priority:**
1. `qmd` - Semantic search (if installed)
2. `rg` - Ripgrep text search (fallback)
3. `grep` - Basic search (last resort)

## Install qmd (Recommended)

qmd provides semantic search - much better than text matching.

```bash
# Install bun (if needed)
curl -fsSL https://bun.sh/install | bash

# Install qmd
bun install -g https://github.com/tobi/qmd
```

Optionally, index explicitly or watch for changes:
```bash
qmd index ~/.claude/conversation-index
qmd watch ~/.claude/conversation-index
```

## Configuration

Environment variables:
- `CLAUDE_INDEX_DIR`: Override default index directory

Edit `~/.claude/hooks/save-conversation.py` to change:
- `SAVE_INTERVAL`: How often Stop hook saves (default: every 5 responses)
- Truncation limits for content

## File Structure

**Global install** (`~/.claude/`):
```
~/.claude/
├── bin/
│   ├── claude-search
│   └── claude-conversations
├── hooks/
│   └── save-conversation.py
├── skills/
│   ├── search-conversations/SKILL.md
│   └── list-conversations/SKILL.md
├── conversation-index/
│   └── conv-*.md, conv-*.jsonl
└── settings.json
```

**Project install** (`<project>/.claude/`):
```
my-project/.claude/
├── bin/
├── hooks/
├── skills/
├── conversation-index/  # (gitignored)
└── settings.json
```

## Add to Your CLAUDE.md

```markdown
**Previous Context:** When needing context from past conversations:
\`\`\`bash
~/.claude/bin/claude-search "your query"
\`\`\`
```

## Uninstall

```bash
./uninstall.sh           # Global
./uninstall.sh --project # Project (in cwd)
```
