#!/bin/bash
# Search indexed conversations using qmd (semantic) or rg (fallback)

INDEX_DIR="${CLAUDE_INDEX_DIR:-$HOME/.claude/conversation-index}"
QUERY="$*"

if [ -z "$QUERY" ]; then
    echo "Usage: search.sh <query>"
    echo ""
    echo "Searches indexed Claude conversations."
    echo "Uses qmd for semantic search if available, otherwise rg."
    echo ""
    echo "Index directory: $INDEX_DIR"
    exit 1
fi

if [ ! -d "$INDEX_DIR" ]; then
    echo "Index directory not found: $INDEX_DIR"
    echo "Run some Claude sessions first to populate it."
    exit 1
fi

# Try qmd first (semantic search)
if command -v qmd &> /dev/null; then
    echo "=== Semantic Search (qmd) ==="
    qmd search "$INDEX_DIR" "$QUERY"
    exit 0
fi

# Fallback to ripgrep
if command -v rg &> /dev/null; then
    echo "=== Text Search (rg) ==="
    echo "Note: Install qmd for semantic search"
    echo ""

    # Search with context, case insensitive, only markdown files
    rg -i \
        --type md \
        --context 3 \
        --heading \
        --line-number \
        --color always \
        --smart-case \
        "$QUERY" \
        "$INDEX_DIR" 2>/dev/null || echo "No matches found for: $QUERY"
    exit 0
fi

# Last resort: grep
echo "=== Text Search (grep) ==="
echo "Note: Install rg or qmd for better search"
echo ""
grep -r -i -n --include="*.md" -C 3 "$QUERY" "$INDEX_DIR" 2>/dev/null || echo "No matches found for: $QUERY"
