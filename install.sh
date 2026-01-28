#!/bin/bash
set -e

# Claude Conversation Indexer - Installation Script
# Installs hooks for saving conversation history for semantic search
#
# Usage:
#   ./install.sh          # Auto-detect (project if markers found, else global)
#   ./install.sh --global # Force global install (~/.claude/)
#   ./install.sh --project [path]  # Force project install (.claude/ in path or cwd)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Project detection markers (ordered by priority)
# AI/IDE tool markers first (most indicative), then general project markers
PROJECT_MARKERS=(
    # AI/IDE tool markers (high priority)
    ".claude"
    "CLAUDE.md"
    "claude.md"
    "agents.md"
    "AGENTS.md"
    ".cursor"
    ".copilot"
    ".aider"
    ".continue"
    # General project markers (fallback)
    ".git"
    "package.json"
    "pyproject.toml"
    "Cargo.toml"
    "go.mod"
    "Makefile"
    "CMakeLists.txt"
    "build.gradle"
    "pom.xml"
    "requirements.txt"
    "Gemfile"
    "mix.exs"
    "deno.json"
    "composer.json"
)

# Detect if a directory looks like a project root
detect_project_root() {
    local dir="$1"
    for marker in "${PROJECT_MARKERS[@]}"; do
        if [ -e "$dir/$marker" ]; then
            echo "$marker"
            return 0
        fi
    done
    return 1
}

# Find project root by walking up directories
find_project_root() {
    local dir="$(pwd)"
    while [ "$dir" != "/" ]; do
        if marker=$(detect_project_root "$dir"); then
            echo "$dir"
            return 0
        fi
        dir="$(dirname "$dir")"
    done
    return 1
}

# Parse arguments
INSTALL_MODE=""  # Empty means auto-detect
PROJECT_PATH=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --global|-g)
            INSTALL_MODE="global"
            shift
            ;;
        --project|-p)
            INSTALL_MODE="project"
            if [[ -n "$2" && ! "$2" =~ ^- ]]; then
                PROJECT_PATH="$2"
                shift
            fi
            shift
            ;;
        --help|-h)
            echo "Usage: ./install.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  (no args)             Auto-detect: project if markers found, else global"
            echo "  --global, -g          Force global install to ~/.claude/"
            echo "  --project, -p [path]  Force project install to .claude/ directory"
            echo "                        If path not specified, uses current directory"
            echo "  --help, -h            Show this help"
            echo ""
            echo "Project markers detected (in priority order):"
            echo "  AI/IDE: .claude, CLAUDE.md, agents.md, .cursor, .copilot, .aider"
            echo "  General: .git, package.json, pyproject.toml, Cargo.toml, go.mod, etc."
            echo ""
            echo "Examples:"
            echo "  ./install.sh                      # Auto-detect"
            echo "  ./install.sh --global             # Force global"
            echo "  ./install.sh --project            # Force project in cwd"
            echo "  ./install.sh --project ~/myproj   # Force project in ~/myproj"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage"
            exit 1
            ;;
    esac
done

# Auto-detect if mode not specified
if [ -z "$INSTALL_MODE" ]; then
    if PROJECT_ROOT=$(find_project_root); then
        INSTALL_MODE="project"
        PROJECT_PATH="$PROJECT_ROOT"
        DETECTED_MARKER=$(detect_project_root "$PROJECT_ROOT")
        echo "Detected project root: $PROJECT_ROOT (found $DETECTED_MARKER)"
    else
        INSTALL_MODE="global"
        echo "No project markers found, defaulting to global install"
    fi
    echo ""
fi

# Set paths based on install mode
if [ "$INSTALL_MODE" = "project" ]; then
    if [ -z "$PROJECT_PATH" ]; then
        PROJECT_PATH="$(pwd)"
    fi
    PROJECT_PATH="$(cd "$PROJECT_PATH" && pwd)"  # Resolve to absolute path
    CLAUDE_DIR="$PROJECT_PATH/.claude"
    INDEX_DIR="$PROJECT_PATH/.claude/conversation-index"
    INSTALL_DESC="project ($PROJECT_PATH)"
else
    CLAUDE_DIR="$HOME/.claude"
    INDEX_DIR="$HOME/.claude/conversation-index"
    INSTALL_DESC="global (~/.claude)"
fi

HOOKS_DIR="$CLAUDE_DIR/hooks"
BIN_DIR="$CLAUDE_DIR/bin"
SKILLS_DIR="$CLAUDE_DIR/skills"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"

echo "=== Claude Conversation Indexer ==="
echo "Installing: $INSTALL_DESC"
echo ""

# Create directories
echo "Creating directories..."
mkdir -p "$HOOKS_DIR"
mkdir -p "$BIN_DIR"
mkdir -p "$SKILLS_DIR"
mkdir -p "$INDEX_DIR"

# Copy hook script
echo "Installing hook script..."
cp "$SCRIPT_DIR/hooks/save-conversation.py" "$HOOKS_DIR/"
chmod +x "$HOOKS_DIR/save-conversation.py"

# Copy utility scripts
echo "Installing utility scripts..."
cp "$SCRIPT_DIR/search.sh" "$BIN_DIR/claude-search"
cp "$SCRIPT_DIR/list.sh" "$BIN_DIR/claude-conversations"
chmod +x "$BIN_DIR/claude-search" "$BIN_DIR/claude-conversations"

# Install skills
echo "Installing skills..."
cp -r "$SCRIPT_DIR/skills/search-conversations" "$SKILLS_DIR/"
cp -r "$SCRIPT_DIR/skills/list-conversations" "$SKILLS_DIR/"
echo "  Installed /search-conversations skill"
echo "  Installed /list-conversations skill"

# Update search script to use the correct index directory for project installs
if [ "$INSTALL_MODE" = "project" ]; then
    # Patch the default INDEX_DIR in the installed scripts
    sed -i.bak "s|INDEX_DIR=\"\${CLAUDE_INDEX_DIR:-\$HOME/.claude/conversation-index}\"|INDEX_DIR=\"\${CLAUDE_INDEX_DIR:-$INDEX_DIR}\"|" "$BIN_DIR/claude-search"
    sed -i.bak "s|INDEX_DIR=\"\${CLAUDE_INDEX_DIR:-\$HOME/.claude/conversation-index}\"|INDEX_DIR=\"\${CLAUDE_INDEX_DIR:-$INDEX_DIR}\"|" "$BIN_DIR/claude-conversations"
    rm -f "$BIN_DIR/claude-search.bak" "$BIN_DIR/claude-conversations.bak"
fi

# Generate settings with correct hook path
echo "Configuring hooks..."

# For project installs, use relative path; for global, use absolute
if [ "$INSTALL_MODE" = "project" ]; then
    HOOK_CMD="python3 \"\$CLAUDE_PROJECT_DIR/.claude/hooks/save-conversation.py\""
else
    HOOK_CMD="python3 $HOOKS_DIR/save-conversation.py"
fi

# Create the settings content
SETTINGS_CONTENT=$(cat <<EOF
{
  "hooks": {
    "PreCompact": [
      {
        "matcher": "auto",
        "hooks": [
          {
            "type": "command",
            "command": "$HOOK_CMD",
            "timeout": 15
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "$HOOK_CMD",
            "timeout": 10
          }
        ]
      }
    ]
  }
}
EOF
)

if [ -f "$SETTINGS_FILE" ]; then
    # Backup existing settings
    cp "$SETTINGS_FILE" "$SETTINGS_FILE.backup.$(date +%Y%m%d-%H%M%S)"
    echo "  Backed up existing settings"

    # Check if jq is available for merging
    if command -v jq &> /dev/null; then
        # Merge hooks into existing settings
        TEMP_FILE=$(mktemp)
        echo "$SETTINGS_CONTENT" | jq -s '.[0] * .[1]' "$SETTINGS_FILE" - > "$TEMP_FILE"
        mv "$TEMP_FILE" "$SETTINGS_FILE"
        echo "  Merged hooks into existing settings"
    else
        echo ""
        echo "  WARNING: jq not installed. Cannot auto-merge settings."
        echo "  Please manually add the hooks to $SETTINGS_FILE"
        echo ""
        echo "  Install jq with: brew install jq"
        echo ""
        echo "  Hooks to add:"
        echo "$SETTINGS_CONTENT" | head -20
        echo ""
    fi
else
    # Just write the settings file
    echo "$SETTINGS_CONTENT" > "$SETTINGS_FILE"
    echo "  Created new settings file"
fi

# Add to .gitignore for project installs
if [ "$INSTALL_MODE" = "project" ]; then
    GITIGNORE="$PROJECT_PATH/.gitignore"
    if [ -f "$GITIGNORE" ]; then
        if ! grep -q "\.claude/conversation-index" "$GITIGNORE" 2>/dev/null; then
            echo "" >> "$GITIGNORE"
            echo "# Claude conversation index (local)" >> "$GITIGNORE"
            echo ".claude/conversation-index/" >> "$GITIGNORE"
            echo "  Added conversation-index to .gitignore"
        fi
    fi
fi

echo ""
echo "=== Installation Complete ==="
echo ""
echo "Mode:           $INSTALL_DESC"
echo "Hook script:    $HOOKS_DIR/save-conversation.py"
echo "Search script:  $BIN_DIR/claude-search"
echo "List script:    $BIN_DIR/claude-conversations"
echo "Index dir:      $INDEX_DIR"
echo "Settings:       $SETTINGS_FILE"
echo ""
echo "Conversations will be saved to: $INDEX_DIR"
echo ""
echo "--- Search Tools ---"
echo ""
echo "Search conversations (uses qmd if available, falls back to rg):"
echo "  $BIN_DIR/claude-search \"your query\""
echo ""
echo "List all indexed conversations:"
echo "  $BIN_DIR/claude-conversations"
echo ""

if [ "$INSTALL_MODE" = "global" ]; then
    echo "--- Optional: Add to PATH ---"
    echo ""
    echo "Add to your shell profile (~/.zshrc or ~/.bashrc):"
    echo "  export PATH=\"\$HOME/.claude/bin:\$PATH\""
    echo ""
    echo "Then you can simply run:"
    echo "  claude-search \"how did we implement auth\""
    echo "  claude-conversations"
    echo ""
fi

echo "--- Add to CLAUDE.md ---"
echo ""
if [ "$INSTALL_MODE" = "project" ]; then
    echo "Add this to your project's CLAUDE.md:"
    echo '```'
    echo '**Previous Context:** Search past conversations:'
    echo '```bash'
    echo ".claude/bin/claude-search \"your query\""
    echo '```'
    echo '```'
else
    echo "Add this to your global or project CLAUDE.md:"
    echo '```'
    echo '**Previous Context:** Search past conversations:'
    echo '```bash'
    echo "~/.claude/bin/claude-search \"your query\""
    echo '```'
    echo '```'
fi
echo ""

echo "--- Skills Installed ---"
echo ""
echo "You can now use these commands in Claude:"
echo "  /search-conversations <query>  - Search past conversations"
echo "  /list-conversations            - List indexed conversations"
echo ""

# Check for qmd and offer to install
echo "--- Semantic Search (qmd) ---"
echo ""
if command -v qmd &> /dev/null; then
    echo "qmd is already installed. Semantic search enabled!"
elif command -v bun &> /dev/null; then
    echo "qmd provides semantic search (better than text search)."
    read -p "Install qmd via bun? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Installing qmd..."
        bun install -g https://github.com/tobi/qmd
        echo "qmd installed! Semantic search enabled."
    else
        echo "Skipped. You can install later with:"
        echo "  bun install -g https://github.com/tobi/qmd"
    fi
else
    echo "For semantic search, install qmd:"
    echo ""
    echo "  # First install bun (if needed):"
    echo "  curl -fsSL https://bun.sh/install | bash"
    echo ""
    echo "  # Then install qmd:"
    echo "  bun install -g https://github.com/tobi/qmd"
    echo ""
    echo "Without qmd, search falls back to ripgrep (text search)."
fi
echo ""
