#!/bin/bash
# List indexed conversations

INDEX_DIR="${CLAUDE_INDEX_DIR:-$HOME/.claude/conversation-index}"

if [ ! -d "$INDEX_DIR" ]; then
    echo "Index directory not found: $INDEX_DIR"
    exit 1
fi

echo "=== Indexed Conversations ==="
echo "Directory: $INDEX_DIR"
echo ""

# List markdown files with stats
for f in "$INDEX_DIR"/*.md; do
    [ -f "$f" ] || continue

    filename=$(basename "$f")
    size=$(wc -c < "$f" | tr -d ' ')
    lines=$(wc -l < "$f" | tr -d ' ')
    messages=$(grep -c "^## [0-9]" "$f" 2>/dev/null || echo "?")
    modified=$(stat -f "%Sm" -t "%Y-%m-%d %H:%M" "$f" 2>/dev/null || stat --format="%y" "$f" 2>/dev/null | cut -d. -f1)

    printf "%-45s %4s msgs  %6s bytes  %s\n" "$filename" "$messages" "$size" "$modified"
done | sort -t'-' -k2 -r

echo ""
total=$(ls -1 "$INDEX_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')
echo "Total: $total conversation(s)"
