#!/bin/bash
# A5: コマンドログ (PreToolUse - Bash)
# 全Bashコマンドをタイムスタンプ付きで記録する監査ログ
# 引き継ぎ書 Hook #7 - Annie監査トレーサビリティ向上

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if [ -n "$COMMAND" ]; then
  LOG_FILE="$HOME/.claude/command-log.txt"
  mkdir -p "$(dirname "$LOG_FILE")"
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $COMMAND" >> "$LOG_FILE"
fi

echo '{"decision":"allow"}'
exit 0
