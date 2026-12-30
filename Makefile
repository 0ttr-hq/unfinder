.PHONY: check lint test

SHELL := /usr/bin/env bash

check: lint test

lint:
	shellcheck install.sh uninstall.sh

test:
	@set -euo pipefail; \
	swift build -c release; \
	swiftc -O -o unfinder Sources/unfinder/main.swift; \
	test "$$(./unfinder --version)" = "unfinder 0.2.0"; \
	./unfinder --help; \
	./unfinder --status
