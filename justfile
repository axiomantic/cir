import? 'justfile.local'

default:
    @just --list

# 1. Dependency Setup
setup:
    uv sync --extra dev

# 2. Test Suite Execution
test:
    @just test-py

test-py:
    uv run --extra dev pytest tests/test_public_api.py

test-all:
    uv run --extra dev pytest -rs

# 3. Linter Execution
lint:
    @just lint-py

lint-py:
    uv run --extra dev ruff check .
    uv run --extra dev ruff format --check .
    uv run --extra dev mypy --strict headerkit

# 4. Formatter Execution
fmt:
    uv run --extra dev ruff format .

# 5. Build Artifacts
build:
    uv build --wheel

# 8. Clean Build Artifacts
clean:
    rm -rf build dist .pytest_cache .ruff_cache .mypy_cache *.egg-info .venv

# 9. Secret Scanning
check-secrets:
    @if command -v gitleaks >/dev/null 2>&1; then \
        gitleaks detect -v; \
    elif command -v pre-commit >/dev/null 2>&1; then \
        pre-commit run gitleaks --all-files; \
    else \
        echo "Error: neither gitleaks nor pre-commit found. Install gitleaks or pre-commit." >&2; exit 1; \
    fi

# 10. Repository Security & Branch Protection
protect-repo:
    python3 scripts/protect_repo.py

check-protection:
    python3 scripts/protect_repo.py --check

# 11. Upstream Template Synchronization & Onboarding
finish-onboarding *FLAGS:
    python3 scripts/onboard.py finish {{ FLAGS }}

update-template:
    #!/usr/bin/env bash
    set -euo pipefail
    PREV_REF=$(git log -1 --grep="Polyform-Template-Ref:" --format="%(trailers:key=Polyform-Template-Ref,valueonly)" 2>/dev/null || true)
    if [ -z "$PREV_REF" ]; then
        PREV_REF=$(grep '^_commit:' .copier-answers.yml 2>/dev/null | cut -d' ' -f2 || echo "unknown")
    fi
    uvx copier update --trust
    NEW_REF=$(grep '^_commit:' .copier-answers.yml 2>/dev/null | cut -d' ' -f2 || echo "HEAD")
    python3 scripts/onboard.py rearm --from "$PREV_REF" --to "$NEW_REF"
