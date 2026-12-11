#!/bin/sh
set -e

# pwndbg (modern GDB plugin for CTF/exploit development)
# https://github.com/pwndbg/pwndbg
if command -v gdb >/dev/null 2>&1 && [ ! -e ~/.pwndbg/ ]; then
  curl -qsL 'https://install.pwndbg.re' | sh -s -- -t pwndbg-gdb
fi

if command -v nvim >/dev/null 2>&1 && [ ! -e ~/.config/nvim ]; then
  git clone https://github.com/hitalin/AstroNvim ~/.config/nvim/
fi

if command -v tmux >/dev/null 2>&1 && [ ! -e ~/.tmux/ ]; then
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi


# proto (version manager for Node.js, pnpm, bun, etc.)
# https://moonrepo.dev/proto
if [ ! -e ~/.proto/ ]; then
  curl -fsSL https://moonrepo.dev/install/proto.sh | bash
  export PATH="$HOME/.proto/bin:$PATH"
  proto install node lts
  proto install pnpm latest
  proto install bun latest
  # Global npm packages via pnpm
  pnpm add -g wrangler cf @devcontainers/cli @biomejs/biome @getpaseo/cli
fi

if command -v claude >/dev/null 2>&1 && [ ! -e ~/.claude/ ]; then
  curl -fsSL https://claude.ai/install.sh | bash
fi

# ctx: 過去のコーディングエージェントのセッション履歴をローカル検索する CLI
# https://github.com/ctxrs/ctx — Bazel ビルドで nixpkgs 未収録のため公式インストーラを使用
if ! command -v ctx >/dev/null 2>&1; then
  curl -fsSL https://ctx.rs/install | sh
fi

# Unity CLI (`unity`): Editor/モジュール/プロジェクト/認証を端末から管理する公式 CLI
# https://docs.unity.com/en-us/unity-cli — 単一バイナリを ~/.local/bin/unity に置く（要 glibc 2.34+）
#   UNITY_CLI_SKIP_SETUP=1 : インストーラが全エージェントへ skill を自動注入するのを止め、
#                            下で Claude Code 向けだけを明示的に入れる
#   unity setup claude     : 公式 plugin (unity@claude-plugins-official) を user scope で導入。
#                            `unity skill install claude-code` は ~/.claude/skills が symlink
#                            だと書き込みを拒否するので plugin 経路を使う
# 認証は対話が必要なので手動: `unity auth login`（CI は UNITY_SERVICE_ACCOUNT_ID/SECRET）
if ! command -v unity >/dev/null 2>&1; then
  curl -fsSL https://unity.com/install.sh | UNITY_CLI_SKIP_SETUP=1 bash
  export PATH="$HOME/.local/bin:$PATH"
  unity config update-check off
  unity analytics opt-out
  if command -v claude >/dev/null 2>&1; then
    unity setup claude --non-interactive || true
  fi
fi

if command -v rye >/dev/null 2>&1 && [ ! -e ~/.rye/ ]; then
  rye init
  rye config --set-bool behavior.use-uv=true
fi

if command -v uv >/dev/null 2>&1; then
  uv tool install claude-monitor
  uv tool install linode-cli
  # CTF/Security tools
  uv tool install pwntools
  uv tool install ropper
  uv tool install ROPgadget
  uv tool install frida-tools     # 動的計測: frida / frida-trace
  uv tool install volatility3     # メモリフォレンジック: vol
  # shodan CLI — 1.31.0 は pkg_resources 依存のため setuptools<81 を同梱
  uv tool install --with 'setuptools<81' shodan
  # angr(記号実行)は library なので ipython に同梱し `uvx --with angr python` で使う
  uv tool install --with angr --with angrop --with pwntools --with ropper \
    --with capstone --with unicorn ipython
  # pyghidra-mcp (AI-assisted reverse engineering / Ghidra MCP server)
  # https://github.com/clearbluejar/pyghidra-mcp  — Ghidra本体は apt(下記)で導入
  uv tool install pyghidra-mcp
  # spec-kit (Spec-Driven Development CLI; `specify` command)
  # https://github.com/github/spec-kit — 各プロジェクトに /speckit.* コマンドを注入
  uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@v0.12.4
  # 複式簿記 (plain text accounting) — 帳簿は ghq:hitalin/beancount (private)
  # beancount v3 が入れるのは bean-check / bean-format / bean-doctor / bean-example のみ。
  # v3 で bean-query は beanquery に分離されたため個別に入れる
  # （importer 基盤の beangulp は取り込みを自動化するときに追加）。
  uv tool install beancount
  uv tool install beanquery
  # fava: 帳簿の Web UI（依存に beancount を含むため別 venv になる）
  uv tool install fava
fi

# Hermes Agent (self-improving AI agent by Nous Research)
# https://github.com/NousResearch/hermes-agent
# 公式インストーラが内部で uv を使い ~/.hermes に clone + venv + editable install する
# （uv tool install では skills 同期等の postinstall が走らないため公式経路が筋が良い）。
#   --skip-setup   : APIキー入力の対話ウィザードを回避（後で `hermes setup` を手動実行）
#   --skip-browser : Playwright/Chromium の巨大DLを回避（必要時 install.sh を --ensure browser で再実行）
if command -v uv >/dev/null 2>&1 && [ ! -e ~/.hermes/ ]; then
  curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh \
    | bash -s -- --skip-setup --skip-browser
fi

if command -v go >/dev/null 2>&1 && [ ! -e ~/.go/ ]; then
  go install github.com/x-motemen/ghq@latest
  go install github.com/d-kuro/gwq/cmd/gwq@latest
  go install github.com/sachaos/todoist@latest
  go install github.com/mikoto2000/devcontainer.vim@latest
  go install github.com/rhysd/actionlint/cmd/actionlint@latest
  go install github.com/go-task/task/v3/cmd/task@latest
  go install github.com/jesseduffield/lazygit@latest
  go install github.com/go-task/task/v3/cmd/task@latest
fi

# ── AI-CTF 環境 (Kali GNU/Linux 前提) ────────────────────────────────
# 静的解析=Ghidra MCP / 動的解析=GDB MCP / カテゴリ別サブエージェント(claude/agents) +
# ctf-skills を組み合わせた最先端 CTF 用構成。詳細は claude/agents/*.md 参照。
if [ "$(. /etc/os-release 2>/dev/null; echo "$ID")" = "kali" ]; then
  # RE/forensics ツール群（Ghidra は pyghidra-mcp の解析エンジン。openjdk も依存で入る）
  # ※ one-gadget は apt に無く ruby gem。pwn 用 docker サンドボックス内に同梱済み。
  if ! command -v ghidra >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y ghidra gdb-multiarch radare2 binwalk foremost apktool
  fi
fi

# GDB/LLDB MCP サーバ (MDB-MCP) — 動的解析を AI から操作
if command -v uv >/dev/null 2>&1 && [ ! -e "$HOME/opt/MDB-MCP" ]; then
  mkdir -p "$HOME/opt"
  git clone --depth 1 https://github.com/smadi0x86/MDB-MCP.git "$HOME/opt/MDB-MCP"
  ( cd "$HOME/opt/MDB-MCP" && uv sync )
fi

# ctf-skills — web/pwn/crypto/rev/forensics… のカテゴリスキル集 (vendored: git追跡しない)
# https://github.com/ljagiello/ctf-skills
if command -v npx >/dev/null 2>&1 && [ ! -e "$HOME/.agents/skills/ctf-pwn" ]; then
  npx --yes skills add ljagiello/ctf-skills
fi

# MCP サーバを Claude Code に登録 (user scope, 冪等)
if command -v claude >/dev/null 2>&1; then
  claude mcp get ghidra >/dev/null 2>&1 || \
    claude mcp add ghidra -s user -- "$HOME/dotfiles/bin/ghidra-mcp-server"
  claude mcp get gdb >/dev/null 2>&1 || \
    claude mcp add gdb -s user -- uv run --directory "$HOME/opt/MDB-MCP" server.py
fi

if grep -qi microsoft /proc/version; then
  curl -L -o "$HOME/wsl2-ssh-agent" https://github.com/mame/wsl2-ssh-agent/releases/latest/download/wsl2-ssh-agent
  chmod 755 "$HOME/wsl2-ssh-agent"

  cd /tmp
  curl -L -o release.tar.gz https://github.com/nullpo-head/WSL-Hello-sudo/releases/latest/download/release.tar.gz
  tar xzf release.tar.gz
  cd release
  ./install.sh

  # wslu: WSL utilities (wslview, wslpath, etc.)
  if ! command -v wslview >/dev/null 2>&1; then
    sudo apt-get install -y wslu
  fi
fi

echo "Finished!"
