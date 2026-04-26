#!/bin/bash
# A1: 機密ファイル保護 (PreToolUse - Write|Edit)
# .env、認証情報、APIキー、トークンを含むファイルへの書き込みをブロック

INPUT=$(cat)

# tool_inputからfile_pathを抽出
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // .tool_input.path // empty')

if [ -z "$FILE_PATH" ]; then
  echo '{"decision":"allow"}'
  exit 0
fi

BASENAME=$(basename "$FILE_PATH")
LOWER_PATH=$(echo "$FILE_PATH" | tr '[:upper:]' '[:lower:]')
LOWER_BASE=$(echo "$BASENAME" | tr '[:upper:]' '[:lower:]')

BLOCKED=false
REASON=""

# .envファイル (.env, .env.local, .env.production, etc.)
if echo "$LOWER_BASE" | grep -qE '^\.env($|\.)'; then
  BLOCKED=true
  REASON=".envファイルへの書き込みはブロックされています: $BASENAME"
fi

# 認証情報・シークレット系ファイル
if echo "$LOWER_BASE" | grep -qE '(credentials|secrets?|tokens?|private[_-]?key|service[_-]?account|auth[_-]?config)'; then
  BLOCKED=true
  REASON="認証情報ファイルへの書き込みはブロックされています: $BASENAME"
fi

# 特定の機密ファイル名
if echo "$LOWER_BASE" | grep -qE '^(id_rsa|id_ed25519|id_ecdsa|\.htpasswd|\.netrc|\.pgpass|keystore|truststore)'; then
  BLOCKED=true
  REASON="機密ファイルへの書き込みはブロックされています: $BASENAME"
fi

# パス内に secrets/ や credentials/ が含まれる場合
if echo "$LOWER_PATH" | grep -qE '/(secrets|credentials|private[_-]?keys?)/'; then
  BLOCKED=true
  REASON="機密ディレクトリ内のファイルへの書き込みはブロックされています: $FILE_PATH"
fi

# APIキー・トークンを含むJSON/YAML設定ファイルのファイル名チェック
if echo "$LOWER_BASE" | grep -qE '(api[_-]?key|access[_-]?token|client[_-]?secret)'; then
  BLOCKED=true
  REASON="APIキー/トークンファイルへの書き込みはブロックされています: $BASENAME"
fi

if [ "$BLOCKED" = true ]; then
  jq -n --arg msg "$REASON" '{"decision":"block","reason":$msg}'
  exit 2
fi

echo '{"decision":"allow"}'
exit 0
