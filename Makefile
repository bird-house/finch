# Configuration
APP_ROOT := $(abspath $(lastword $(MAKEFILE_LIST))/..)
APP_NAME := finch
# auto-updated by bump version
APP_VERSION ?= 0.14.1-dev.0
APP_REPO ?= birdhouse

WPS_URL = http://localhost:5000

# Used in target refresh-notebooks to make it looks like the notebooks have
# been refreshed from the production server below instead of from the local dev
# instance so the notebooks can also be used as tutorial notebooks.
OUTPUT_URL = https://pavics.ouranos.ca/wpsoutputs/finch

SANITIZE_FILE := https://github.com/Ouranosinc/PAVICS-e2e-workflow-tests/raw/master/notebooks/output-sanitize.cfg

# end of configuration

define PRINT_HELP_PYSCRIPT
import re, sys

for line in sys.stdin:
	match = re.match(r'^([a-zA-Z_-]+):.*?## (.*)$$', line)
	if match:
		target, help = match.groups()
		print("%-20s %s" % (target, help))
	else:
		match = re.match(r'^## (.*)$$', line)
		if match:
			help = match.groups()[0]
			print("\n%s" % (help))
endef
export PRINT_HELP_PYSCRIPT

BROWSER := python -c "$$BROWSER_PYSCRIPT"

.DEFAULT_GOAL := help

help: ## print this help message (Default)
	@python -c "$$PRINT_HELP_PYSCRIPT" < $(MAKEFILE_LIST)

## Service targets:

start: ## start finch service as daemon (background process)
	@echo "Starting application ..."
	@-bash -c "$(APP_NAME) start -d"

stop: ## stop finch service
	@echo "Stopping application ..."
	@-bash -c "$(APP_NAME) stop"

restart: stop start  ## restart finch service
	@echo "Restarting application ..."

status: ## show status of finch service
	@echo "Showing status ..."
	@-bash -c "$(APP_NAME) status"

## Build targets:

install: ## install finch application
	@echo "Installing application ..."
	@python -m pip install --editable .
	@echo "\nStart service with \`make start\` and stop with \`make stop\`."

install-dev: install ## install dependencies needed for development (all)
	@echo "Installing development requirements for tests and docs ..."
	@python -m pip install --group dev

develop: install-dev ## install finch application with development libraries
	@-bash -c 'prek install'

clean: clean-build clean-pyc clean-test ## remove all build, test, coverage and Python artifacts

clean-build: ## remove build artifacts
	@echo "Removing build artifacts ..."
	@-rm -fr build/
	@-rm -fr dist/
	@-rm -fr .eggs/
	@-find . -name '*.egg-info' -exec rm -fr {} +
	@-find . -name '*.egg' -exec rm -f {} +
	@-find . -name '*.log' -exec rm -fr {} +
	@-find . -name '*.sqlite' -exec rm -fr {} +

clean-pyc: ## remove Python file artifacts
	@echo "Removing Python file artifacts ..."
	@-find . -name '*.pyc' -exec rm -f {} +
	@-find . -name '*.pyo' -exec rm -f {} +
	@-find . -name '*~' -exec rm -f {} +
	@-find . -name '__pycache__' -exec rm -fr {} +

clean-test: ## remove test and coverage artifacts
	@echo "Removing test artifacts ..."
	@-rm -fr .pytest_cache

clean-dist: clean  ## remove git ignored files and directories
	@echo "Running 'git clean' ..."
	@git diff --quiet HEAD || echo "There are uncommitted changes! Aborting 'git clean' ..."
	## do not use git clean -e/--exclude here, add them to .gitignore instead
	@-git clean -dfx

clean-docs: ## remove documentation artifacts
	@echo "Removing documentation artifacts ..."
	@-rm -f docs/source/apidoc/finch*.rst
	@-rm -f docs/source/apidoc/modules.rst
	$(MAKE) -C docs clean

install-lint: ## install dependencies needed for linting
	@python -m pip install --quiet --group lint

install-docs: install ## install dependencies needed for building the docs
	@python -m pip install --quiet --group docs

install-test: install ## install dependencies needed for standard testing
	@python -m pip install --quiet --group test

install-tox: ## install base dependencies needed for running tox
	@python -m pip install --quiet --group tox

lint: install-lint ## check style
	@echo "Running code style checks ..."
	@bash -c 'python -m ruff check src/finch tests'
	@bash -c 'python -m ruff format --check src/finch'
	@bash -c 'python -m flake8 --config=.flake8 src/finch'
	@bash -c 'python -m vulture src/finch tests'
	@bash -c 'python -m deptry src/finch'
	@bash -c 'python -m yamllint --config-file=.yamllint.yaml src/finch'

## Testing targets:

test: install-test ## run tests quickly with the default Python
	@echo "Running tests (skip slow and online tests) ..."
	@bash -c 'pytest -v -m "not slow and not online" tests/'

test-all: ## run all tests with the default Python
	@echo "Running all tests (including slow and online tests) ..."
	@bash -c 'pytest -v tests/'

test-tox: install-tox ## run tests on every available Python version with tox
	@bash -c 'tox'

test-notebooks: notebook-sanitizer ## run notebook-based tests
	@echo "Running notebook-based tests"
	@bash -c "env WPS_URL=$(WPS_URL) pytest --nbval --rootdir tests/ --verbose $(CURDIR)/docs/source/notebooks/ --nbval-sanitize-with $(CURDIR)/docs/source/output-sanitize.cfg --ignore $(CURDIR)/docs/source/notebooks/.ipynb_checkpoints"

test-notebooks-lax: notebook-sanitizer ## run tests on notebooks but don't be so strict about outputs
	@echo "Running notebook-based tests"
	@bash -c "env WPS_URL=$(WPS_URL) pytest --nbval-lax --rootdir tests/ --verbose $(CURDIR)/docs/source/notebooks/ --ignore $(CURDIR)/docs/source/notebooks/.ipynb_checkpoints"

coverage: install-test ## check code coverage quickly with the default Python
	@bash -c 'coverage run --source finch -m pytest'
	@bash -c 'coverage report -m'
	@bash -c 'coverage html'
	$(BROWSER) htmlcov/index.html

## Sphinx targets:

autodoc: install-docs clean-docs ## create sphinx-apidoc files
	@bash -c 'sphinx-apidoc -o docs/source/apidoc --private --module-first src/finch'

autodoc-noindex: install-docs clean-docs ## create sphinx-apidoc files without indexing
	@bash -c 'env SPHINX_APIDOC_OPTIONS="members,undoc-members,show-inheritance,noindex" sphinx-apidoc -o docs/source/apidoc --private --module-first src/finch'

build-docs: autodoc-noindex ## generate Sphinx HTML documentation, including API docs
	@echo "Generating docs with Sphinx ..."
	$(MAKE) -C docs html

docs: build-docs ## generate Sphinx HTML documentation, including API docs
	@echo "Open your browser to: file:/$(APP_ROOT)/docs/build/html/index.html"
	## do not execute xdg-open automatically since it hangs ReadTheDocs and job does not complete
	@echo "xdg-open $(APP_ROOT)/docs/build/html/index.html"
ifndef READTHEDOCS
	$(BROWSER) docs/_build/html/index.html
endif

servedocs: docs ## compile the docs watching for changes
	@echo "Compiling the docs and watching for changes ..."
	$(MAKE) -C docs livehtml

notebook-sanitizer: ## sanitize notebooks with configuration file
	@echo "Copying notebook output sanitizer ..."
	@-bash -c "curl -L $(SANITIZE_FILE) -o $(CURDIR)/docs/source/output-sanitize.cfg --silent"

refresh-notebooks: ## refreshing all notebook outputs under docs/source/notebooks
	@echo "Refresh all notebook outputs under docs/source/notebooks"
	@bash -c 'for nb in $(CURDIR)/docs/source/notebooks/*.ipynb; do WPS_URL="$(WPS_URL)" jupyter nbconvert --to notebook --execute --ExecutePreprocessor.timeout=60 --output "$$nb" "$$nb"; sed -i "s@$(WPS_URL)/outputs/@$(OUTPUT_URL)/@g" "$$nb"; done; cd $(APP_ROOT)'

## Deployment targets:

dist: clean ## build source and wheel package
	@echo "Building source and wheel package ..."
	@python -m flit build
	@-bash -c 'ls -l dist/'

release: dist ## upload source and wheel packages
	@echo "Uploading source and wheel packages ..."
	@python -m flit publish dist/*

## Docker targets:

docker-build: ## build docker image
	@echo "Building docker image ..."
	@docker build -t "$(APP_REPO)/$(APP_NAME):$(APP_VERSION)" .
