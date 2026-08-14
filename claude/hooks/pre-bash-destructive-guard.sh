#!/bin/sh
# PreToolUse hook: permission deny の glob では捕捉しきれない破壊的コマンドを検出
# （フラグ後置・引数なし・ラッパー経由などのバイパス対策。permissions.deny と多層防御）
set -e

INPUT=$(cat)
COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty')

[ -z "$COMMAND" ] && exit 0

deny() {
  jq -n --arg r "$1" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

match() {
  printf '%s' "$COMMAND" | grep -Eq "$1"
}

# rm の再帰削除（フラグの順序・分割・long option を問わず）が / ~ $HOME を対象
if match '(^|[^[:alnum:]_./-])rm[[:space:]]+((-[a-zA-Z]+|--[a-z-]+)[[:space:]]+)*(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)'; then
  # shellcheck disable=SC2016  # $HOME はリテラルの regex パターン
  match '[[:space:]]["'\'']?(/|~|\$HOME)/?["'\'']?\**[[:space:]]*([;|&]|$)' \
    && deny "rm の再帰削除がルート/ホームディレクトリを対象にしています。"
fi

# ファイルシステム/ブロックデバイスの破壊
match '(^|[^[:alnum:]_-])mkfs(\.[a-z0-9]+)?[[:space:]]' \
  && deny "mkfs によるファイルシステム作成は手動で実行してください。"
match '(^|[^[:alnum:]_-])dd[[:space:]][^;|&]*of=/dev/(sd|hd|vd|nvme|mmcblk)' \
  && deny "dd によるブロックデバイスへの書き込みは禁止です。"
match '>[[:space:]]*/dev/(sd|hd|vd|nvme|mmcblk)' \
  && deny "ブロックデバイスへのリダイレクトは禁止です。"

# fork bomb
match ':\(\)[[:space:]]*\{[[:space:]]*:[[:space:]]*\|' \
  && deny "fork bomb パターンを検出しました。"

# 再帰的な chmod 777
match '(^|[^[:alnum:]_-])chmod[[:space:]]+((-[a-zA-Z]+|--[a-z-]+)[[:space:]]+)*-[a-zA-Z]*R[a-zA-Z]*[[:space:]]+0?777[[:space:]]' \
  && deny "再帰的な chmod 777 は禁止です。適切な権限を個別に設定してください。"

# git push --force / -f（フラグ後置も検出。--force-with-lease は許可）
if match '(^|[^[:alnum:]_-])git[[:space:]]+push([[:space:]]|$)'; then
  match '(--force(=[^[:space:]]*)?([[:space:]]|$)|[[:space:]]-f([[:space:]]|$))' \
    && deny "git push --force は禁止です。必要なら --force-with-lease を使用してください。"
fi

# git reset --hard（引数なしは permissions.deny の glob をすり抜けるため hook で捕捉）
match '(^|[^[:alnum:]_-])git[[:space:]]+reset[[:space:]]+[^;|&]*--hard' \
  && deny "git reset --hard は禁止です。git reset --soft か git stash を検討してください。"

# ダウンロードした内容をシェルへ直接パイプ実行
match '(^|[^[:alnum:]_-])(curl|wget)[^;|&]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z|da|k)?sh([[:space:]]|$)' \
  && deny "ダウンロード内容のシェルへの直接パイプ実行は禁止です。一度ファイルに保存し内容を確認してください。"

exit 0
