---
name: list-conversations
description: List all indexed Claude conversations. Use when you need to see what past conversations are available for searching.
user-invocable: true
allowed-tools: Bash
---

# List Indexed Conversations

Show all saved conversation transcripts that are available for searching.

## Usage

When invoked with `/list-conversations`, display available conversation history.

## Instructions

1. Run the list command:

```bash
~/.claude/bin/claude-conversations
```

Or for project-level installs:
```bash
.claude/bin/claude-conversations
```

2. Present the results showing:
   - Conversation filenames with timestamps
   - Number of messages in each
   - File sizes

## When to Use

- Before searching, to see what's available
- To check if recent conversations have been indexed
- To understand the scope of searchable history
