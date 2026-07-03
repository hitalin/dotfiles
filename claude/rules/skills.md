# スキル管理

Claude Code / opencode のスキル（`SKILL.md`）は「置き場所」ではなく
**誰が所有し source of truth がどこか**で3カテゴリに分けて管理する。

## 配置場所

| エージェント | スキルディレクトリ | リポジトリ実体 |
|------|------|------|
| Claude Code | `~/.claude/skills/` | `dotfiles/claude/skills/` |
| opencode | `~/.config/opencode/skills/` | `config/opencode/skills/` |

どちらも `.gitignore` は **allowlist 方式**（`/*` で全無視 → `!<name>/` で自作のみ追跡）。

## 3カテゴリ

### ① 自作スキル
自分で `SKILL.md` を書いたもの。source of truth はリポジトリ。**git 追跡する。**
- 目印: frontmatter に `user-invocable` / `disable-model-invocation` / `argument-hint` / `allowed-tools` を持つ（vendored には無い）。
- 追加手順:
  1. `<skills-dir>/<name>/SKILL.md` を作成（frontmatter 必須）
  2. 同じ `skills/.gitignore` に `!<name>/` を追記（**忘れると git に黙殺される**）
  3. `make skills-audit` で漏れがないか確認
  4. commit

### ② vendored / 自動インストール
wrangler・cloudflare CLI・その他ツールが勝手に入れるもの（cloudflare 系, wrangler 等）。
- **git 追跡しない**（現状どおり ignore のまま放置でよい）。
- **ファイルではなく「入れるコマンド」を管理する。** 別マシンで再現したいなら、そのツールのセットアップコマンドを `dotfiles/set.sh` に1行書く。個々のスキルファイルを追いかけたりコミットしたりしない（更新のたびに差分が汚れ、上流と二重管理になる）。

### ③ プロジェクト固有
`npx gsd-opencode --local` のように `./.opencode/` や `<project>/.claude/` に書くもの。
- **そのプロジェクトのリポジトリの持ち物。** dotfiles/config には入れない。追跡/無視はプロジェクト側で判断する。

## 検査

```sh
make skills-audit          # dotfiles で実行。両スキルディレクトリを横断検査
```

- `[!]` 自作なのに allowlist 漏れ → `.gitignore` に `!<name>/` を追記（漏れがあると exit 1）
- `[?]` vendored なのに追跡対象 → 意図的なピン留めか確認
