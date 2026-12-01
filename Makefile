SRC_DIR := src
OUT_DIR := out
SOURCES := $(wildcard $(SRC_DIR)/*.md)
OUTPUTS := $(patsubst $(SRC_DIR)/%.md,$(OUT_DIR)/%.html,$(SOURCES))

.PHONY: all check build test clean ci deps package

all: test

$(OUT_DIR):
	mkdir -p $(OUT_DIR)

node_modules: package-lock.json
	npm ci
	@touch node_modules

deps: node_modules ## install exactly what the lock file says

$(OUT_DIR)/%.html: $(SRC_DIR)/%.md package-lock.json | $(OUT_DIR) node_modules
	@echo "  BUILD $< -> $@"
	@npm run --silent build -- $< $@

check:
	@if [ ! -d $(SRC_DIR) ] || [ -z "$(SOURCES)" ]; then \
	  echo "ERROR: no .md files found in $(SRC_DIR)"; exit 1; \
	fi
	@echo "check: found $(words $(SOURCES)) source(s)"

build: $(OUTPUTS)

test: build ## run the test suite against what was built
	@npm test --silent

package: test ## produce the versioned artifact
	npm pack

serve: build  ## run the site as a service (settings from the environment)
	node tools/server.js

clean: ## remove all generated files
	rm -rf $(OUT_DIR) coverage *.tgz

ci: clean deps check lint test package  ## everything, in pipeline order

lint: node_modules  ## static analysis: seconds, so it runs first
	npm run --silent lint

.PHONY: lint coverage

coverage: build  ## the tests again, writing coverage/lcov.info for SonarQube
	@mkdir -p coverage
	node --test --experimental-test-coverage \
	  --test-reporter=spec --test-reporter-destination=stdout \
	  --test-reporter=lcov --test-reporter-destination=coverage/lcov.info
.PHONY: serve
