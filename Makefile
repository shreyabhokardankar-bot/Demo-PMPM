# One command: `make` — creates a local venv, installs DuckDB, builds the PMPM file.
VENV := .venv
PY   := $(VENV)/bin/python

run: $(VENV)/.ok
	$(PY) run.py

$(VENV)/.ok: requirements.txt
	python3 -m venv $(VENV)
	$(PY) -m pip install -q -r requirements.txt
	touch $@

.PHONY: run
