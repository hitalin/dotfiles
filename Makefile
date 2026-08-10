EXCLUDE_FILES  = .git .gitmodules .gitignore
INSTALL_TARGET = $(wildcard .??*)
DOTFILES       = $(filter-out $(EXCLUDE_FILES), $(INSTALL_TARGET))

VIM_PATH      = $(HOME)/.vim
CLAUDE_PATH   = $(HOME)/.claude
GEMINI_PATH   = $(HOME)/.gemini
PROTO_PATH    = $(HOME)/.proto
GNUPG_PATH    = $(HOME)/.gnupg
HERMES_PATH   = $(HOME)/.hermes

CLAUDE_LINKS  = CLAUDE.md settings.json rules skills hooks agents
PROTO_LINKS   = .prototools config.toml
GNUPG_LINKS   = gpg-agent.conf pinentry-auto.sh
HERMES_LINKS  = config.yaml

.PHONY: init deploy uninstall list claude-deploy proto-deploy gnupg-deploy hermes-deploy skills-audit

$(VIM_PATH):
	ln -sfnv $(PWD)/vim $@
claude-deploy:
	@mkdir -p $(CLAUDE_PATH)
	@$(foreach item, $(CLAUDE_LINKS), ln -sfnv $(PWD)/claude/$(item) $(CLAUDE_PATH)/$(item);)
$(GEMINI_PATH):
	ln -sfnv $(PWD)/gemini $@
proto-deploy:
	@mkdir -p $(PROTO_PATH)
	@$(foreach item, $(PROTO_LINKS), ln -sfnv $(PWD)/proto/$(item) $(PROTO_PATH)/$(item);)
gnupg-deploy:
	@mkdir -p $(GNUPG_PATH)
	@chmod 700 $(GNUPG_PATH)
	@$(foreach item, $(GNUPG_LINKS), ln -sfnv $(PWD)/gnupg/$(item) $(GNUPG_PATH)/$(item);)
hermes-deploy:
	@mkdir -p $(HERMES_PATH)
	@$(foreach item, $(HERMES_LINKS), ln -sfnv $(PWD)/hermes/$(item) $(HERMES_PATH)/$(item);)

init: $(VIM_PATH) claude-deploy $(GEMINI_PATH) proto-deploy gnupg-deploy hermes-deploy

deploy: init
	@$(foreach val, $(DOTFILES), ln -sfnv $(abspath $(val)) $(HOME)/$(val);)

uninstall:
	@unlink $(VIM_PATH)
	@$(foreach item, $(CLAUDE_LINKS), unlink $(CLAUDE_PATH)/$(item) 2>/dev/null || true;)
	@$(foreach item, $(PROTO_LINKS), unlink $(PROTO_PATH)/$(item) 2>/dev/null || true;)
	@$(foreach item, $(GNUPG_LINKS), unlink $(GNUPG_PATH)/$(item) 2>/dev/null || true;)
	@$(foreach item, $(HERMES_LINKS), unlink $(HERMES_PATH)/$(item) 2>/dev/null || true;)
	@$(foreach val, $(DOTFILES), unlink $(HOME)/$(val);)

list:
	@$(foreach val, $(DOTFILES), /bin/ls -dF $(val);)

# 自作スキルの allowlist 漏れを検査（~/.claude/skills と ~/.config/opencode/skills）
skills-audit:
	@claude/bin/skills-audit.sh
