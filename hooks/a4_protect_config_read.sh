#!/bin/bash
# A4: 機密設定ファイル読み取りブロック (PreToolUse - Read|Bash)
# トークン・認証情報を含む設定ファイルの直接読み取りを防止

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty')

# Read ツールの場合
if [ "$TOOL_NAME" = "Read" ]; then
  FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')
  if [ -z "$FILE_PATH" ]; then
    echo '{"decision":"allow"}'
    exit 0
  fi

  LOWER_PATH=$(echo "$FILE_PATH" | tr '[:upper:]' '[:lower:]')

  # 認証情報・トークンを含む設定ファイル名のチェック
  BASENAME=$(basename "$FILE_PATH")
  LOWER_BASE=$(echo "$BASENAME" | tr '[:upper:]' '[:lower:]')

  if echo "$LOWER_BASE" | grep -qE '(credentials|tokens?|private[_-]?key|auth[_-]?config|service[_-]?account)\.(json|yaml|yml|env)$'; then
    jq -n '{"decision":"block","reason":"⛔ 認証情報・トークンを含む設定ファイルの直接読み取りはブロックされています。"}\'
    exit 2
  fi
fi

# Bash ツールの場合
if [ "$TOOL_NAME" = "Bash" ]; then
  COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

  # cat/head/tail で認証情報ファイルを読もうとしている
  if echo "$COMMAND" | grep -qiE '(cat|head|tail|less|more)\s.*(credentials|tokens?|private[_-]?key|auth[_-]?config|service[_-]?account)\.(json|yaml|yml|env)'; then
    jq -n '{"decision":"block","reason":"⛔ 認証情報・トークンを含む設定ファイルのcat読み取りはブロックされています。"}\'
    exit 2
  fi
fi

echo '{"decision":"allow"}'
exit 0
