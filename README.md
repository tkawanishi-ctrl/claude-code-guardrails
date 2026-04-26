# ノンエンジニアのための Claude Code ガードレール設定パック

Claude Codeを安全に使うための設定ファイル一式です。

> **GitHubは完全オープンです。**
> エンジニアの方はそのままご利用ください。ファイルを見ればわかります。
> ノンエンジニアの方向けのセットアップ解説はnoteで公開しています。

---

## このパックに含まれるもの

```
guardrails-pack/
├── README.md               ← このファイル
├── settings.json           ← 危険なコマンドを自動ブロック（7パターン）
├── CLAUDE.md               ← AIへの基本ルール指示書
└── hooks/
    ├── a1_protect_secrets.sh   ← 機密ファイルへの書き込みをブロック
    ├── a2_dangerous_command_guard.sh  ← 破壊的コマンドをブロック
    ├── a4_protect_config_read.sh      ← 認証情報ファイルの読み取りをブロック
    └── a5_command_log.sh   ← 全コマンドをログに記録
```

---

## セットアップ手順（5分）

### Step 1: settings.json を配置

```bash
cp settings.json ~/projects/.claude/settings.json
```

すでに settings.json がある場合は `deny` セクションを既存ファイルにマージしてください。

### Step 2: hooks を配置

```bash
mkdir -p ~/.claude/hooks
cp hooks/*.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/*.sh
```

### Step 3: settings.json に hooks を登録

`~/.claude/settings.json` に以下を追加してください（または `~/projects/.claude/settings.json`）：

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [{"type": "command", "command": "~/.claude/hooks/a1_protect_secrets.sh"}]
      },
      {
        "matcher": "Bash",
        "hooks": [
          {"type": "command", "command": "~/.claude/hooks/a2_dangerous_command_guard.sh"},
          {"type": "command", "command": "~/.claude/hooks/a4_protect_config_read.sh"},
          {"type": "command", "command": "~/.claude/hooks/a5_command_log.sh"}
        ]
      }
    ]
  }
}
```

### Step 4: CLAUDE.md を配置

```bash
cp CLAUDE.md ~/projects/CLAUDE.md
```

すでに CLAUDE.md がある場合は内容をマージしてください。

### Step 5: CLAUDE.md の会社固有部分を書き換え

CLAUDE.md 内の `【ここを書き換えてください】` セクションを自社のルールに合わせて編集してください。

---

## 設定内容の説明

### settings.json が防ぐもの
| コマンド | リスク |
|---------|--------|
| `rm -rf` | フォルダの大量削除 |
| `git push --force` | リモートリポジトリの強制上書き |
| `git reset --hard` | コミット履歴の強制リセット |
| `git branch -D` | ブランチの強制削除 |
| `cat .env` | .envファイルの内容露出 |

### hooks が防ぐもの
- **a1**: .env、credentials、tokenなど機密ファイルへの書き込み
- **a2**: rm -rf、DROP TABLE、chmod 777 など破壊的コマンドの実行
- **a4**: 認証情報を含む設定ファイルのcat読み取り
- **a5**: 全Bashコマンドを `~/.claude/command-log.txt` に記録（監査ログ）

---

## ライセンス

MIT License — 自由にご利用・改変ください。

---

*このパックに関するノンエンジニア向け解説記事はnoteで公開しています。*
