#!/bin/sh
# skills-audit.sh — スキルの allowlist 漏れ／誤追跡を検査する。
#
# 自作スキル（frontmatter に user-invocable 等を持つ）が .gitignore の
# allowlist から漏れて git に黙殺される事故を機械的に検出する。
# vendored（ツールが自動投入）スキルが誤って追跡対象になっていないかも見る。
#
# 使い方:
#   skills-audit.sh [SKILLS_DIR ...]
#   引数なし → ~/.claude/skills と ~/.config/opencode/skills を検査
#
# 終了コード: allowlist 漏れが1件でもあれば 1（CI/pre-commit で使える）。
set -eu

# vendored には無く自作スキルにだけ現れる frontmatter フィールド＝自作の目印
AUTHORED_MARKERS='^(user-invocable|disable-model-invocation|argument-hint|allowed-tools):'

dirs="${*:-$HOME/.claude/skills $HOME/.config/opencode/skills}"

status=0
for base in $dirs; do
  [ -d "$base" ] || continue
  # symlink を実体へ解決（git はリポジトリ実体で動かす）
  real=$(cd "$base" && pwd -P)
  printf '\n== %s ==\n' "$real"

  for skill in "$real"/*/; do
    [ -f "${skill}SKILL.md" ] || continue
    name=$(basename "$skill")

    # frontmatter（先頭の --- ブロック）だけ抽出して自作/vendored を判定
    fm=$(awk 'NR==1 && $0=="---"{f=1;next} f && $0=="---"{exit} f{print}' "${skill}SKILL.md")
    if printf '%s\n' "$fm" | grep -qE "$AUTHORED_MARKERS"; then
      kind=authored
    else
      kind=vendored
    fi

    # allowlist されていれば ignore されない（＝追跡対象）
    if git -C "$real" check-ignore -q "${skill%/}" 2>/dev/null; then
      ignored=yes
    else
      ignored=no
    fi

    if [ "$kind" = authored ] && [ "$ignored" = yes ]; then
      printf '  [!]  %-24s 自作なのに allowlist 漏れ → .gitignore に "!%s/" を追記\n' "$name" "$name"
      status=1
    elif [ "$kind" = vendored ] && [ "$ignored" = no ]; then
      printf '  [?]  %-24s vendored だが追跡対象 → 意図的にピン留めか確認\n' "$name"
    elif [ "$kind" = authored ]; then
      printf '  [ok] %-24s 自作 / 追跡\n' "$name"
    else
      printf '  [ok] %-24s vendored / 無視\n' "$name"
    fi
  done
done

[ "$status" -eq 0 ] && printf '\nallowlist 漏れなし。\n' || printf '\n[!] allowlist 漏れあり（上記）。\n'
exit "$status"
