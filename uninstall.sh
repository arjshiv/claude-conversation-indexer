#!/bin/bash
set -e

# Claude Conversation Indexer - Uninstallation Script
#
# Usage:
#   ./uninstall.sh          # Uninstall from global (~/.claude/)
#   ./uninstall.sh --global # Uninstall from global (~/.claude/)
#   ./uninstall.sh --project [path]  # Uninstall from project

# Parse arguments
INSTALL_MODE="global"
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
            echo "Usage: ./uninstall.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --global, -g          Uninstall from ~/.claude/ (default)"
            echo "  --project, -p [path]  Uninstall from project .claude/ directory"
            echo "  --help, -h            Show this help"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Set paths based on install mode
if [ "$INSTALL_MODE" = "project" ]; then
    if [ -z "$PROJECT_PATH" ]; then
        PROJECT_PATH="$(pwd)"
    fi
    PROJECT_PATH="$(cd "$PROJECT_PATH" && pwd)"
    CLAUDE_DIR="$PROJECT_PATH/.claude"
    INSTALL_DESC="project ($PROJECT_PATH)"
else
    CLAUDE_DIR="$HOME/.claude"
    INSTALL_DESC="global (~/.claude)"
fi

HOOKS_DIR="$CLAUDE_DIR/hooks"
BIN_DIR="$CLAUDE_DIR/bin"
SKILLS_DIR="$CLAUDE_DIR/skills"
INDEX_DIR="$CLAUDE_DIR/conversation-index"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"

echo "=== Uninstalling Claude Conversation Indexer ==="
echo "Mode: $INSTALL_DESC"
echo ""

# Remove hook script
if [ -f "$HOOKS_DIR/save-conversation.py" ]; then
    rm "$HOOKS_DIR/save-conversation.py"
    echo "Removed hook script"
fi

# Remove utility scripts
if [ -f "$BIN_DIR/claude-search" ]; then
    rm "$BIN_DIR/claude-search"
    echo "Removed claude-search"
fi
if [ -f "$BIN_DIR/claude-conversations" ]; then
    rm "$BIN_DIR/claude-conversations"
    echo "Removed claude-conversations"
fi

# Remove skills
if [ -d "$SKILLS_DIR/search-conversations" ]; then
    rm -rf "$SKILLS_DIR/search-conversations"
    echo "Removed search-conversations skill"
fi
if [ -d "$SKILLS_DIR/list-conversations" ]; then
    rm -rf "$SKILLS_DIR/list-conversations"
    echo "Removed list-conversations skill"
fi

# Note about settings
echo ""
echo "NOTE: Hook configuration in $SETTINGS_FILE was not removed."
echo "You may want to manually remove the PreCompact and Stop hooks."
echo ""

# Ask about index directory
if [ -d "$INDEX_DIR" ]; then
    echo "Index directory exists: $INDEX_DIR"
    read -p "Delete indexed conversations? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "$INDEX_DIR"
        echo "Deleted index directory"
    else
        echo "Kept index directory"
    fi
fi

echo ""
echo "=== Uninstallation Complete ==="
