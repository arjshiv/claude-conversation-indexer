---
name: search-conversations
description: Search past Claude conversations for context. Use when you need to recall previous discussions, decisions, implementation details, or context that may have been compacted away.
user-invocable: true
allowed-tools: Bash, Read
argument-hint: [query]
---

# Search Past Conversations

Search the indexed conversation history for relevant context from previous sessions.

## Usage

When invoked with `/search-conversations <query>`, search for relevant past conversations.

## Instructions

1. Run the search command with the user's query:

```bash
~/.claude/bin/claude-search "$ARGUMENTS"
```

Or for project-level installs:
```bash
.claude/bin/claude-search "$ARGUMENTS"
```

2. Parse the results and summarize the most relevant findings

3. If no results found, suggest:
   - Trying different keywords
   - Checking if conversations have been indexed yet
   - Running `~/.claude/bin/claude-conversations` to see what's available

## When to Use

- User asks "what did we discuss about X?"
- You need context about previous implementation decisions
- Looking for code patterns or approaches used before
- Recalling debugging sessions or solutions
- Finding previous architectural discussions
