GITHUB_USER := lyraphase
REPO_NAME := homebrew-right2repair
REPO := $(GITHUB_USER)/$(REPO_NAME)
CASK_NAMES := $(patsubst %.rb,%,$(patsubst Casks/%,%,$(wildcard Casks/*.rb)))
FORMULA_NAMES := $(patsubst %.rb,%,$(patsubst Formula/%,%,$(wildcard Formula/*.rb)))
PKG_ID :=
HOMEBREW_LIBRARY_TAPS := $(shell brew --repo)/Library/Taps
TAP_DIR := $(HOMEBREW_LIBRARY_TAPS)/$(GITHUB_USER)
HOMEBREW_RUBOCOP_YML := $(shell brew --repo)/Library/.rubocop.yml
RUBOCOP_DIRECTIVE_COP := Style/DisableCopsWithinSourceCodeDirective

DEFAULT_GOAL: help ## no-help

.PHONY: help install test allow-rubocop-disable-directives

help: ## Shows this generated help info for Makefile targets
	@grep -E '^[a-zA-Z_-]+:' $(MAKEFILE_LIST) | awk '{ c=split($$0,resultArr,/:+/) ; if ( !(resultArr[c-1] in targets) ) { if ( /:.*##/ ) { if ( ! /no-help/ ) { sub(/^.*## ?/," ",resultArr[c]); targets[resultArr[c-1]] = resultArr[c]; } } else { targets[resultArr[c-1]] = "" } } } END { for (target in targets) { printf "\033[36m%-30s\033[0m %s\n", target, targets[target] } }' | sort

$(TAP_DIR): ## no-help
	mkdir -p $(TAP_DIR)

$(TAP_DIR)/$(REPO_NAME):
	ln -s $(PWD) $(TAP_DIR)/$(REPO_NAME)

install: $(TAP_DIR) $(TAP_DIR)/$(REPO_NAME) ## Install Tap via git checkout symlink (development mode)
	brew tap --repair
	brew tap

test: #install ## Run tests
	brew audit --cask $(CASK_NAMES)
	brew install --cask --verbose $(CASK_NAMES)
	brew install --verbose $(FORMULA_NAMES)
#	pkgutil --pkgs=$(PKG_ID)

# CI only: patches the Homebrew installation's own RuboCop config so this Tap
# may use `# rubocop:disable` directives (e.g. for Homebrew 5.0.x / macOS 12
# compatibility). `brew style` always uses Homebrew's config for Taps.
# - BSD sed (macOS) treats `-i''` as `-i` and takes `-e` as the backup suffix,
#   leaving a `.rubocop.yml-e` backup; it is always removed (idempotent), and
#   the removal never changes the recipe's exit status (sed's status is kept).
# - Fails loudly if upstream reformats `.rubocop.yml` and the patch no longer applies.
allow-rubocop-disable-directives: ## CI only - allow RuboCop disable directives in this Tap (patches Homebrew's .rubocop.yml)
	sed -i'' -e '/$(subst /,\/,$(RUBOCOP_DIRECTIVE_COP)):/{n;s/.*Enabled: true/  Enabled: false/;}' "$(HOMEBREW_RUBOCOP_YML)"; \
	  sed_status=$$?; \
	  rm -f "$(HOMEBREW_RUBOCOP_YML)-e" || true; \
	  exit $$sed_status
	@grep -A1 '^$(RUBOCOP_DIRECTIVE_COP):' "$(HOMEBREW_RUBOCOP_YML)" | grep -q 'Enabled: false' || \
	  { echo "ERROR: could not disable $(RUBOCOP_DIRECTIVE_COP) in $(HOMEBREW_RUBOCOP_YML)" >&2; exit 1; }
	@echo "Disabled $(RUBOCOP_DIRECTIVE_COP) in $(HOMEBREW_RUBOCOP_YML)"

clean:: ## Remove temporary/build files.
	rm -rf $(TAP_DIR)/$(REPO_NAME)
