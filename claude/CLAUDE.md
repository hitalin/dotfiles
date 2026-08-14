# Claude Code ユーザー設定

すべてのプロジェクトで共通の指示。詳細ルールは `rules/` に分離され自動ロードされる。
ハーネス構成（hooks / permissions / skills 管理）は `dotfiles/claude/README.md` を参照。

## 言語

- 常に日本語で会話
- 技術用語は英語のまま（変に翻訳しない）
- 簡潔に、要点を押さえて回答

## ツールスタック

| 用途 | ツール |
|------|--------|
| Node.js | proto + pnpm |
| Python | rye + uv |
| Go | go install |
| Rust | cargo |
| タスクランナー | task / just |
| リンター | biome, shellcheck |
| GDB | pwndbg |
| RE | Ghidra + pyghidra-mcp |

新ツールは proto/uv/go install/cargo で管理（手動インストール禁止）。
