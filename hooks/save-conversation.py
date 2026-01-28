#!/usr/bin/env python3
"""
Save Claude Code conversation history for semantic indexing.

This hook saves conversation transcripts to a directory that can be indexed
by qmd (or other semantic search tools) for better context retrieval than
Claude's built-in compaction/summary.

Triggers:
- PreCompact (auto): When context is filling up, before compaction
- Stop: After each Claude response (with deduplication)

Output: Markdown files in ~/.claude/conversation-index/
"""
import json
import sys
import os
from pathlib import Path
from datetime import datetime
import hashlib
import fcntl

# Configuration
INDEX_DIR = Path(os.environ.get('CLAUDE_INDEX_DIR', Path.home() / ".claude" / "conversation-index"))
CHECKPOINT_FILE = INDEX_DIR / ".checkpoint"
LOCK_FILE = INDEX_DIR / ".lock"

# Save every N stops (to avoid too frequent saves)
SAVE_INTERVAL = 5
COUNTER_FILE = INDEX_DIR / ".counter"


def acquire_lock():
    """Acquire file lock to prevent concurrent writes."""
    INDEX_DIR.mkdir(parents=True, exist_ok=True)
    lock_fd = open(LOCK_FILE, 'w')
    try:
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        return lock_fd
    except BlockingIOError:
        lock_fd.close()
        return None


def release_lock(lock_fd):
    """Release file lock."""
    if lock_fd:
        fcntl.flock(lock_fd, fcntl.LOCK_UN)
        lock_fd.close()


def get_transcript_hash(transcript_path):
    """Get hash of transcript to detect changes."""
    try:
        with open(transcript_path, 'rb') as f:
            return hashlib.md5(f.read()).hexdigest()[:16]
    except Exception:
        return None


def get_counter():
    """Get and increment the stop counter."""
    try:
        if COUNTER_FILE.exists():
            count = int(COUNTER_FILE.read_text().strip())
        else:
            count = 0
        COUNTER_FILE.write_text(str(count + 1))
        return count
    except Exception:
        return 0


def should_save(transcript_path, force=False):
    """Check if we should save (avoid duplicates, respect interval)."""
    if force:
        return True, "forced"

    current_hash = get_transcript_hash(transcript_path)
    if not current_hash:
        return False, "no hash"

    # Check if content changed
    try:
        if CHECKPOINT_FILE.exists():
            checkpoint = json.loads(CHECKPOINT_FILE.read_text())
            if checkpoint.get('hash') == current_hash:
                return False, "unchanged"
    except Exception:
        pass

    # Check interval for Stop events
    count = get_counter()
    if count % SAVE_INTERVAL != 0:
        return False, f"interval ({count}/{SAVE_INTERVAL})"

    return True, "save"


def extract_content(content):
    """Extract text from various content formats."""
    if isinstance(content, str):
        return content

    if isinstance(content, list):
        text_parts = []
        for block in content:
            if isinstance(block, dict):
                if block.get('type') == 'text':
                    text_parts.append(block.get('text', ''))
                elif block.get('type') == 'tool_use':
                    tool_name = block.get('name', 'unknown')
                    text_parts.append(f"[Tool: {tool_name}]")
                elif block.get('type') == 'tool_result':
                    # Truncate long tool results
                    result = str(block.get('content', ''))[:500]
                    text_parts.append(f"[Result: {result}...]")
            elif isinstance(block, str):
                text_parts.append(block)
        return '\n'.join(text_parts)

    return str(content) if content else ''


def parse_transcript(transcript_path):
    """Parse the JSONL transcript file."""
    messages = []

    with open(transcript_path, 'r') as f:
        for line_num, line in enumerate(f):
            if not line.strip():
                continue
            try:
                msg = json.loads(line)

                # Determine role
                role = msg.get('type') or msg.get('role') or 'unknown'

                # Extract content
                content = extract_content(msg.get('content', msg.get('message', '')))

                if content and len(content.strip()) > 0:
                    messages.append({
                        'role': role,
                        'content': content[:15000],  # Truncate very long content
                        'line': line_num
                    })
            except json.JSONDecodeError:
                continue

    return messages


def save_as_markdown(messages, output_file, session_id):
    """Save messages as markdown for semantic indexing."""
    with open(output_file, 'w') as f:
        f.write(f"# Claude Conversation - {session_id}\n")
        f.write(f"**Saved:** {datetime.now().isoformat()}\n")
        f.write(f"**Messages:** {len(messages)}\n\n")
        f.write("---\n\n")

        for i, msg in enumerate(messages):
            role = msg['role'].upper()
            content = msg['content'].strip()

            # Use headers for easy navigation
            f.write(f"## {i+1}. {role}\n\n")
            f.write(f"{content}\n\n")
            f.write("---\n\n")

    return output_file


def save_as_jsonl(messages, output_file, session_id):
    """Save messages as JSONL for programmatic access."""
    jsonl_file = output_file.with_suffix('.jsonl')

    with open(jsonl_file, 'w') as f:
        for msg in messages:
            record = {
                'session': session_id,
                'role': msg['role'],
                'content': msg['content'],
                'saved_at': datetime.now().isoformat()
            }
            f.write(json.dumps(record) + '\n')

    return jsonl_file


def update_checkpoint(transcript_path, output_file):
    """Update checkpoint with current state."""
    checkpoint = {
        'hash': get_transcript_hash(transcript_path),
        'last_save': datetime.now().isoformat(),
        'output_file': str(output_file)
    }
    CHECKPOINT_FILE.write_text(json.dumps(checkpoint, indent=2))


def main():
    try:
        hook_input = json.load(sys.stdin)
    except json.JSONDecodeError as e:
        print(f"Invalid JSON input: {e}", file=sys.stderr)
        sys.exit(0)

    transcript_path = hook_input.get('transcript_path')
    hook_event = hook_input.get('hook_event_name', '')
    trigger = hook_input.get('trigger', '')
    session_id = hook_input.get('session_id', 'unknown')[:12]

    if not transcript_path or not Path(transcript_path).exists():
        sys.exit(0)

    # Determine if this is a forced save (PreCompact auto = context filling)
    force_save = (hook_event == 'PreCompact' and trigger == 'auto')

    # Check if we should save
    should, reason = should_save(transcript_path, force=force_save)

    if not should:
        # Silent exit - no need to log skips
        sys.exit(0)

    # Acquire lock
    lock_fd = acquire_lock()
    if not lock_fd:
        print("Could not acquire lock, skipping", file=sys.stderr)
        sys.exit(0)

    try:
        INDEX_DIR.mkdir(parents=True, exist_ok=True)

        # Parse transcript
        messages = parse_transcript(transcript_path)

        if not messages:
            sys.exit(0)

        # Generate output filename
        timestamp = datetime.now().strftime('%Y%m%d-%H%M%S')
        output_file = INDEX_DIR / f"conv-{timestamp}-{session_id}.md"

        # Save in both formats
        save_as_markdown(messages, output_file, session_id)
        save_as_jsonl(messages, output_file, session_id)

        # Update checkpoint
        update_checkpoint(transcript_path, output_file)

        # Log success (visible in hook output)
        print(f"[conversation-indexer] Saved {len(messages)} messages to {output_file.name}", file=sys.stderr)

    except Exception as e:
        print(f"[conversation-indexer] Error: {e}", file=sys.stderr)
    finally:
        release_lock(lock_fd)

    sys.exit(0)


if __name__ == '__main__':
    main()
