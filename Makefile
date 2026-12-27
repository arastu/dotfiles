.DEFAULT_GOAL := help
BREWFILE := home/.Brewfile

.PHONY: help install dry-run link unlink brew brew-dump lint

help: ## Show this help
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-10s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Full setup: Homebrew, packages, symlinks, zflash
	./install.sh

dry-run: ## Show what install would do, change nothing
	./install.sh --dry-run

link: ## (Re)create the symlinks in the home directory
	./install.sh --link-only

unlink: ## Remove the symlinks from the home directory
	./install.sh --unlink

brew: ## Install everything in the Brewfile
	brew bundle --file $(BREWFILE)

brew-dump: ## Rewrite the Brewfile from what is installed now
	brew bundle dump --force --describe --file $(BREWFILE)

lint: ## Shellcheck the scripts, syntax-check the zsh files, scan for secrets
	shellcheck install.sh
	zsh -n home/.zshrc home/.zshenv home/.zsh/aliases home/.zsh/exports home/.zsh/functions home/.zsh/options home/.config/rex/bin/*.sh
	gitleaks dir --no-banner --redact .
