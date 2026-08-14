# Claude Code ハーネス構成

`make claude-deploy` で `CLAUDE.md` / `settings.json` / `rules` / `skills` / `hooks` / `agents` が
`~/.claude/` にシンボリックリンクされる（この README はリンク対象外、人間向けドキュメント）。

## 構成

```
claude/
├── CLAUDE.md        # ユーザーグローバル指示（Claude 向け。人間向け情報はここに書かない）
├── settings.json    # permissions・hooks・env などハーネス本体
├── rules/           # モジュール化ルール（自動ロード。paths frontmatter で条件付きロード）
├── skills/          # 自作 skills（allowlist 方式 .gitignore、詳細は rules/skills.md）
├── agents/          # カスタムサブエージェント（CTF 系など）
├── hooks/           # フックスクリプト（POSIX sh、shellcheck クリーンを維持）
└── bin/             # skills-audit.sh などの管理スクリプト
```

## Hooks 一覧

| スクリプト | イベント | 役割 |
|-----------|---------|------|
| pre-bash-credential-guard.sh | PreToolUse(Bash) | ハードコードされたトークン・秘密鍵パターンを deny |
| pre-bash-destructive-guard.sh | PreToolUse(Bash) | 破壊的コマンド（rm -rf /・force push・pipe-to-shell 等）を deny |
| post-edit-format.sh | PostToolUse(Write\|Edit) | 言語別フォーマッタで自動整形（async） |
| post-compact-reminder.sh | SessionStart(compact) | compact 後に重要ルールを再注入 |
| stop-uncommitted-reminder.sh | Stop | 未コミット変更を検知してリマインド |
| subagent-context-inject.sh | SubagentStart | サブエージェントに日本語応答ルールを注入 |
| statusline.sh | statusLine | git branch + dirty/ahead/behind 表示 |

## Permissions の方針

`Bash(*)` を allow した上で、deny（glob マッチ）+ PreToolUse hook（regex）の多層防御。
permission の glob はフラグ後置や引数なしの変形をすり抜けるため、
その穴を destructive-guard hook が塞ぐ。片方だけに頼らないこと。

## Tips（Claude Code 操作メモ）

- コンテキスト70%超えたら `/compact <要約指示>` を実行（`/context` で使用状況確認）
- 複雑なタスクは Plan Mode（Shift+Tab x2）
- `/effort low|medium|high|xhigh|max|ultracode` で推論の深さを調整
- `/fast` で高速出力モード切替（モデルは変わらず出力が速くなるだけ）
- `/code-review` で現在の差分をレビュー（`ultra` でクラウド多エージェントレビュー）
- `@ファイル名` でファイルをコンテキストに追加
- `/memory` でプロジェクト固有のメモを管理
- `CLAUDE.local.md` で個人設定（.gitignore 対象）
- 調査はサブエージェント委任でメインコンテキストを保護
- 自作 skill の追加手順・検査は `rules/skills.md` と `make skills-audit`
