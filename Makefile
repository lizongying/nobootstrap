.PHONY: test help

help:
	@printf '%s\n' \
	  'make test    run the offline selftest (no network, no compiler needed)'

test:
	sh scripts/selftest.sh
