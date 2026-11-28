.PHONY: test update-agents help

help:
	@printf '%s\n' \
	  'make test                     run the offline selftest' \
	  'make update-agents NO_SRC=DIR refresh templates/agents from a nolang checkout'

test:
	sh scripts/selftest.sh

update-agents:
	@if [ -z "$(NO_SRC)" ]; then \
	    printf '%s\n' 'usage: make update-agents NO_SRC=/path/to/nolang'; exit 1; \
	fi
	@test -d "$(NO_SRC)/.agents" || { printf '%s\n' 'NO_SRC/.agents not found'; exit 1; }
	rsync -a --exclude '__pycache__' --exclude '*.pyc' \
	    "$(NO_SRC)/.agents/" templates/agents/
	@printf '%s\n' 'templates/agents refreshed'
