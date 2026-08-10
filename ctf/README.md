# AI-CTF 環境

Kali GNU/Linux (WSL2) 上に構築した、AI エージェント主導の CTF 解答環境。
2026年時点のベストプラクティス（スキル主軸 + 動的サブエージェント + MCP）に沿う。

## 構成

```
Claude Code (司令塔)
├─ サブエージェント (claude/agents/*.md) … コンテキスト分離 + カテゴリ特化
│   ctf-triage → ctf-pwn / ctf-rev / ctf-web / ctf-crypto / ctf-forensics
├─ スキル (ctf-skills, vendored) … web/pwn/crypto/rev/forensics/misc… の定石
└─ MCP サーバ
    ├─ ghidra (pyghidra-mcp) … 静的解析: decompile / xref / callgraph / rename
    └─ gdb    (MDB-MCP)      … 動的解析: breakpoint / memory / register (GDB+LLDB)
```

補助ツール: pwntools, ROPgadget, ropper, angr, frida, volatility3(`vol`),
radare2, binwalk, foremost, apktool, one_gadget(サンドボックス内)。

## 使い方

問題ディレクトリ（**必ず Linux fs 側**, 例 `~/seccon/xxx`）で Claude Code を起動し、
配布物を渡して「解いて」と言うだけ。`ctf-triage` が分類し専門ソルバへ委任する。
明示的に `ctf-pwn` などを名指ししてもよい。

### pwn サンドボックス

target の Ubuntu/glibc に合わせた exploit 開発・検証コンテナ:

```sh
ctf-sandbox          # ubuntu 24.04 (glibc 2.39)
ctf-sandbox 22.04    # ubuntu 22.04 (glibc 2.35)
```

カレントディレクトリが `/ctf` にマウントされ、gdb が動くよう `SYS_PTRACE` +
`seccomp=unconfined` 付きで起動する。one_gadget もこの中に入っている。

### 記号実行 (angr)

```sh
uvx --with angr python3 solve.py
```

## セットアップ / 再現

`../set.sh` の「AI-CTF 環境」ブロックが全てを冪等に導入する（apt / uv / MDB-MCP /
ctf-skills / MCP 登録）。MCP 登録は `claude/agents` と共に `make deploy` 後に有効。

Ghidra MCP のランチャー実体は `../bin/ghidra-mcp-server`
（`GHIDRA_INSTALL_DIR`/`JAVA_HOME` 自動検出、pyghidra-mcp v0.1.12 の
`--project-path` bug と Ghidra の「`.` 始まりパス拒否」を回避する cwd 方式）。

## WSL2 の勘所

- **作業は Linux fs で。`/mnt/c` 上は Ghidra 解析の I/O が桁違いに遅い。**
- Ghidra のコールドスタートが 30s を超えるため、`claude/settings.json` の
  `MCP_TIMEOUT`/`MCP_TOOL_TIMEOUT` を延長済み。
- Ghidra ヒープは launcher の `MAXMEM`（既定 4G）で調整。巨大バイナリで足りなければ
  `MAXMEM=8G` を export。
- メモリ不足時のみ Windows 側 `C:\Users\<user>\.wslconfig` に
  `[wsl2]\nmemory=16GB\nswap=8GB` を追加（現状 32GB 認識で通常は不要）。

## 注意

- ctf-skills は vendored（`~/.agents/skills/`）。git 追跡せず、更新は
  `npx skills update` / 再導入で行う（`claude/rules/skills.md` のカテゴリ②）。
- 認可された CTF・演習・研究の範囲のみで使用すること。
