#!/bin/bash
# A2: 危険コマンドガード (PreToolUse - Bash)
# 破壊的コマンドを検知してブロック

INPUT=$(cat)

COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if [ -z "$COMMAND" ]; then
  echo '{"decision":"allow"}'
  exit 0
fi

BLOCKED=false
REASON=""

# rm -rf (ルートや広範囲の削除)
if echo "$COMMAND" | grep -qE 'rm\s+(-[a-zA-Z]*r[a-zA-Z]*f|--recursive\s+--force|-[a-zA-Z]*f[a-zA-Z]*r)\s'; then
  BLOCKED=true
  REASON="rm -rf コマンドが検知されました。破壊的操作のためブロックします。"
fi

# git push --force (mainブランチへの強制プッシュ)
if echo "$COMMAND" | grep -qE 'git\s+push\s+.*--force|git\s+push\s+-f'; then
  BLOCKED=true
  REASON="git push --force が検知されました。破壊的操作のためブロックします。"
fi

# git reset --hard
if echo "$COMMAND" | grep -qE 'git\s+reset\s+--hard'; then
  BLOCKED=true
  REASON="git reset --hard が検知されました。破壊的操作のためブロックします。"
fi

# git clean -f
if echo "$COMMAND" | grep -qE 'git\s+clean\s+.*-[a-zA-Z]*f'; then
  BLOCKED=true
  REASON="git clean -f が検知されました。破壊的操作のためブロックします。"
fi

# git branch -D (強制ブランチ削除)
if echo "$COMMAND" | grep -qE 'git\s+branch\s+.*-D'; then
  BLOCKED=true
  REASON="git branch -D が検知されました。ブランチの強制削除はブロックします。"
fi

# git checkout . / git restore . (作業ツリーの一括破棄)
if echo "$COMMAND" | grep -qE 'git\s+checkout\s+\.'; then
  BLOCKED=true
  REASON="git checkout . が検知されました。作業ツリーの一括破棄はブロックします。"
fi

if echo "$COMMAND" | grep -qE 'git\s+restore\s+\.'; then
  BLOCKED=true
  REASON="git restore . が検知されました。作業ツリーの一括破棄はブロックします。"
fi

# DROP TABLE / DROP DATABASE
if echo "$COMMAND" | grep -qiE 'DROP\s+(TABLE|DATABASE|SCHEMA|INDEX)'; then
  BLOCKED=true
  REASON="DROP TABLE/DATABASE が検知されました。破壊的操作のためブロックします。"
fi

# TRUNCATE TABLE
if echo "$COMMAND" | grep -qiE 'TRUNCATE\s+TABLE'; then
  BLOCKED=true
  REASON="TRUNCATE TABLE が検知されました。破壊的操作のためブロックします。"
fi

# DELETE FROM (WHERE句なし)
if echo "$COMMAND" | grep -qiE 'DELETE\s+FROM\s+\w+\s*$|DELETE\s+FROM\s+\w+\s*;'; then
  BLOCKED=true
  REASON="WHERE句なしのDELETE FROM が検知されました。破壊的操作のためブロックします。"
fi

# chmod 777
if echo "$COMMAND" | grep -qE 'chmod\s+777'; then
  BLOCKED=true
  REASON="chmod 777 が検知されました。セキュリティリスクのためブロックします。"
fi

# mkfs (ディスクフォーマット)
if echo "$COMMAND" | grep -qE 'mkfs\b'; then
  BLOCKED=true
  REASON="mkfs が検知されました。破壊的操作のためブロックします。"
fi

# dd (ディスク書き込み)
if echo "$COMMAND" | grep -qE '\bdd\s+.*of=/dev/'; then
  BLOCKED=true
  REASON="dd of=/dev/ が検知されました。破壊的操作のためブロックします。"
fi

# bash -x (.envをsourceするスクリプトでのシークレット漏洩リスク)
if echo "$COMMAND" | grep -qE 'bash\s+-[a-zA-Z]*x[a-zA-Z]*(\s|$)'; then
  BLOCKED=true
  REASON="bash -x はシークレット漏洩リスクがあります。.envをsourceするスクリプトでは絶対に使用禁止。デバッグには個別のecho挿入か、set +x/set -xで囲む方式を使ってください。"
fi

if [ "$BLOCKED" = true ]; then
  jq -n --arg msg "$REASON" '{"decision":"block","reason":$msg}'
  exit 2
fi

# ─────────────────────────────────────────────
# Secrets 漏洩ガード
# ─────────────────────────────────────────────

WARN_MSG=""

# echo / printf で Secrets 変数を直接出力 → deny
# shellcheck disable=SC2016
if echo "$COMMAND" | grep -qE '(echo|printf)\s+.*\$(ANTHROPIC_API_KEY|NOTION_TOKEN|OPENAI_API_KEY|GOOGLE_API_KEY|NOTION_DATABASE_ID)'; then
  REASON="Secrets変数を直接出力するコマンドが検知されました。機密情報保護のためブロックします。"
  jq -n --arg msg "$REASON" '{"decision":"deny","message":$msg}'
  exit 0
fi

# curl -H に Secrets 変数を直接埋め込む → warn
# shellcheck disable=SC2016
if echo "$COMMAND" | grep -qE 'curl\s+.*-H\s+.*\$(ANTHROPIC_API_KEY|NOTION_TOKEN|OPENAI_API_KEY|GOOGLE_API_KEY|NOTION_DATABASE_ID)'; then
  WARN_MSG="警告: curl -H にSecretsが直接埋め込まれています。環境変数経由での渡し方を推奨します。"
fi

# cat .env または source .env → warn
if echo "$COMMAND" | grep -qE '(cat|source)\s+.*\.env'; then
  WARN_MSG="警告: .envファイルを直接読み込もうとしています。機密情報が含まれる可能性があります。"
fi

if [ -n "$WARN_MSG" ]; then
  echo "$WARN_MSG" >&2
fi

echo '{"decision":"allow"}'
exit 0
