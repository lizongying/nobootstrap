NO_LANG_REPO   ?= https://github.com/lizongying/nolang.git
NO_LANG_BRANCH ?= main
AGENTS_DIR     ?= templates/agents

.PHONY: test sync-agents update-agents help

help:
	@printf '%s\n' \
	  'make test                     run the offline selftest' \
	  'make sync-agents              refresh templates/agents/{skills,rules} from $(NO_LANG_REPO) ($(NO_LANG_BRANCH))' \
	  'make update-agents NO_SRC=DIR refresh templates/agents from a nolang checkout'

test:
	sh scripts/selftest.sh

# Fetch skills/rules from the nolang repo without touching the working tree;
# local-only files under skills/rules are kept. See scripts/sync-agents-remote.sh.
sync-agents:
	@NO_LANG_REPO="$(NO_LANG_REPO)" NO_LANG_BRANCH="$(NO_LANG_BRANCH)" \
	    AGENTS_DIR="$(AGENTS_DIR)" sh scripts/sync-agents-remote.sh

update-agents:
	@if [ -z "$(NO_SRC)" ]; then \
	    printf '%s\n' 'usage: make update-agents NO_SRC=/path/to/nolang'; exit 1; \
	fi
	@test -d "$(NO_SRC)/.agents" || { printf '%s\n' 'NO_SRC/.agents not found'; exit 1; }
	rsync -a --exclude '__pycache__' --exclude '*.pyc' \
	    "$(NO_SRC)/.agents/" templates/agents/
	@printf '%s\n' 'templates/agents refreshed'
