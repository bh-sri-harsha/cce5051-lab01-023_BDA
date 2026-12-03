#!/usr/bin/env bash
# CCE 5051 · Lab 01 · Advanced Git
# Builds the practice sandbox used by exercises 2–9.
#
#   ./scripts/setup-scenarios.sh                # build every scenario (first run)
#   ./scripts/setup-scenarios.sh --force        # wipe and rebuild every scenario
#   ./scripts/setup-scenarios.sh ex05 ex06      # rebuild only these scenarios
#
# The sandbox lives OUTSIDE your submission repo (nested repos cause trouble):
#   default: ~/cce5051-lab01-sandbox   (override with LAB_SANDBOX=/some/path)
set -euo pipefail

SANDBOX="${LAB_SANDBOX:-$HOME/cce5051-lab01-sandbox}"
ALL=(ex02 ex03 ex04 ex05 ex06 ex07 ex08 ex09)

die() { echo "ERROR: $*" >&2; exit 1; }

check_git() {
  command -v git >/dev/null || die "git is not installed"
  local v major minor
  v="$(git --version | awk '{print $3}')"
  major="${v%%.*}"; minor="${v#*.}"; minor="${minor%%.*}"
  if (( major < 2 || (major == 2 && minor < 28) )); then
    die "git $v is too old (need 2.28+, lab written for 2.34+)"
  elif (( major == 2 && minor < 34 )); then
    echo "WARNING: git $v detected. The lab is written for git 2.34+; most steps will still work." >&2
  fi
}

# ---------------------------------------------------------------- helpers
T=1767225600   # fixed base time so every student gets the same history shape

# c "message" [author]  – commit everything staged, as a scripted identity
c() {
  local msg="$1" who="${2:-lab-bot}"
  T=$((T + 3600))
  GIT_AUTHOR_NAME="$who" GIT_AUTHOR_EMAIL="$who@example.invalid" \
  GIT_COMMITTER_NAME="$who" GIT_COMMITTER_EMAIL="$who@example.invalid" \
  GIT_AUTHOR_DATE="$T +0530" GIT_COMMITTER_DATE="$T +0530" \
    git commit -q -m "$msg"
}
ca() { git add -A; c "$@"; }

put() { mkdir -p "$(dirname "$1")"; cat > "$1"; }

new_repo() {
  rm -rf "$1"
  git init -q -b main "$1"
  git -C "$1" config commit.gpgsign false
  git -C "$1" config merge.conflictStyle diff3
  mkdir -p "$(git -C "$1" rev-parse --absolute-git-dir)/cce5051"
}

meta() { echo "$(git rev-parse --absolute-git-dir)/cce5051/$1"; }

new_bare() { rm -rf "$1"; git init -q --bare -b main "$1"; }

# ---------------------------------------------------------------- ex02
build_ex02() {
  local r="$SANDBOX/ex02-multi-conflict"; new_repo "$r"; cd "$r"

  put inventory.py <<'EOF'
"""Tiny inventory helpers used by the store."""


def line_total(price, qty):
    return price * qty


def total_value(items):
    """Return the total value of (price, qty) items."""
    return sum(line_total(p, q) for p, q in items)
EOF
  put config.ini <<'EOF'
[store]
name = Corner Books
currency = USD
low_stock_threshold = 5
EOF
  put README.md <<'EOF'
# Corner Books inventory

Helpers for valuing stock.

## Usage

    from inventory import total_value
    total_value([(price, qty), ...])
EOF
  put test_inventory.py <<'EOF'
"""Run with: python3 test_inventory.py"""
from inventory import total_value


def test_basic_total():
    assert total_value([(10, 2), (5, 1)]) == 25


if __name__ == "__main__":
    tests = [f for name, f in sorted(globals().items()) if name.startswith("test_")]
    for t in tests:
        t()
    print(f"OK - {len(tests)} tests passed")
EOF
  ca "Initial inventory module"

  # --- tax team branch
  git switch -q -c feature/tax
  put inventory.py <<'EOF'
"""Tiny inventory helpers used by the store."""


def line_total(price, qty):
    return price * qty


def total_value(items, tax_pct=0):
    """Return the total value of (price, qty) items including sales tax."""
    subtotal = sum(line_total(p, q) for p, q in items)
    return round(subtotal * (100 + tax_pct) / 100, 2)
EOF
  put config.ini <<'EOF'
[store]
name = Corner Books
currency = EUR
low_stock_threshold = 3
EOF
  cat >> README.md <<'EOF'

## Tax

Pass `tax_pct` to add sales tax, e.g. `total_value(items, tax_pct=18)`.
EOF
  put test_inventory.py <<'EOF'
"""Run with: python3 test_inventory.py"""
from inventory import total_value


def test_basic_total():
    assert total_value([(10, 2), (5, 1)]) == 25


def test_tax():
    assert total_value([(100, 1)], tax_pct=18) == 118


if __name__ == "__main__":
    tests = [f for name, f in sorted(globals().items()) if name.startswith("test_")]
    for t in tests:
        t()
    print(f"OK - {len(tests)} tests passed")
EOF
  ca "Add sales tax support" "tax-team"

  # --- pricing team lands on main first
  git switch -q main
  put inventory.py <<'EOF'
"""Tiny inventory helpers used by the store."""


def line_total(price, qty):
    return price * qty


def total_value(items, discount_pct=0):
    """Return the total value of (price, qty) items after a percentage discount."""
    subtotal = sum(line_total(p, q) for p, q in items)
    return round(subtotal * (100 - discount_pct) / 100, 2)
EOF
  put config.ini <<'EOF'
[store]
name = Corner Books
currency = INR
low_stock_threshold = 5
EOF
  cat >> README.md <<'EOF'

## Discounts

Pass `discount_pct` to apply a percentage discount, e.g. `total_value(items, discount_pct=10)`.
EOF
  put test_inventory.py <<'EOF'
"""Run with: python3 test_inventory.py"""
from inventory import total_value


def test_basic_total():
    assert total_value([(10, 2), (5, 1)]) == 25


def test_discount():
    assert total_value([(100, 1)], discount_pct=10) == 90


if __name__ == "__main__":
    tests = [f for name, f in sorted(globals().items()) if name.startswith("test_")]
    for t in tests:
        t()
    print(f"OK - {len(tests)} tests passed")
EOF
  ca "Add percentage discount support" "pricing-team"
  git rev-parse feature/tax > "$(meta tax-tip)"
}

# ---------------------------------------------------------------- ex03
build_ex03() {
  local r="$SANDBOX/ex03-rebase-conflicts"; new_repo "$r"; cd "$r"

  put report.py <<'EOF'
"""Builds a plain-text monthly report."""


def header():
    return "Monthly Report"


def body(rows):
    return "\n".join(f"- {row}" for row in rows)


def footer():
    return "Generated by reportgen"
EOF
  ca "Initial report generator"

  git switch -q -c feature/report-polish
  put report.py <<'EOF'
"""Builds a plain-text monthly report."""


def header(period):
    return f"Monthly Report - {period}"


def body(rows):
    return "\n".join(f"- {row}" for row in rows)


def footer():
    return "Generated by reportgen"
EOF
  ca "Add period to header" "report-dev"
  put summary.py <<'EOF'
"""One-line summary of the report rows."""


def summary(rows):
    return f"{len(rows)} rows"
EOF
  ca "Add row summary" "report-dev"
  put report.py <<'EOF'
"""Builds a plain-text monthly report."""


def header(period):
    return f"Monthly Report - {period}"


def body(rows):
    return "\n".join(f"- {row}" for row in rows)


def footer(pages=1):
    return f"Generated by reportgen - {pages} page(s)"
EOF
  ca "Add page count to footer" "report-dev"

  git switch -q main
  put report.py <<'EOF'
"""Builds a plain-text monthly report."""


def header():
    return "Monthly Sales Report"


def body(rows):
    return "\n".join(f"- {row}" for row in rows)


def footer():
    return "Generated by reportgen"
EOF
  ca "Rename report title"
  put report.py <<'EOF'
"""Builds a plain-text monthly report."""


def header():
    return "Monthly Sales Report"


def body(rows):
    return "\n".join(f"- {row}" for row in rows)


def footer():
    return "Generated by reportgen v2"
EOF
  ca "Add version to footer"
}

# ---------------------------------------------------------------- ex04
build_ex04() {
  local r="$SANDBOX/ex04-undo" o="$SANDBOX/ex04-origin.git"
  new_bare "$o"; new_repo "$r"; cd "$r"
  git remote add origin "$o"

  put greet.py <<'EOF'
def greet(name):
    return f"Hello, {name}!"
EOF
  ca "Add greeting module"
  put farewell.py <<'EOF'
def farewell(name):
    return f"Goodbye, {name}."
EOF
  ca "Add farewell module"
  put greet.py <<'EOF'
def greet(name):
    return f"HELLO, {name.upper()}!!!"
EOF
  ca "Introduce shouting bug" "teammate"
  put README.md <<'EOF'
# Greeter

`greet("Ada")` should return `Hello, Ada!`.
EOF
  ca "Add docs"
  git push -q -u origin main
  git rev-parse HEAD > "$(meta pushed-tip)"

  # local-only work, not pushed yet
  put config_loader.py <<'EOF'
import json


def load(path):
    with open(path) as fh:
        return json.load(fh)
EOF
  ca "Add config loader (part 1)" "you-earlier"
  put config_loader.py <<'EOF'
import json

DEFAULTS = {"greeting": "Hello", "punctuation": "!"}


def load(path):
    with open(path) as fh:
        return {**DEFAULTS, **json.load(fh)}
EOF
  ca "Add config loader (part 2)" "you-earlier"
  put debug_hooks.py <<'EOF'
# TEMPORARY - never commit this
import sys
sys.settrace(lambda *a: print("TRACE", a))
EOF
  ca "Tmp: debug logging" "you-earlier"
}

# ---------------------------------------------------------------- ex05
build_ex05() {
  local r="$SANDBOX/ex05-disaster"; new_repo "$r"; cd "$r"

  put exporter.py <<'EOF'
"""Exports records in different formats."""
EXPORTERS = {}
EOF
  ca "Initial exporter skeleton"
  cat >> exporter.py <<'EOF'


def to_csv(rows):
    return "\n".join(",".join(map(str, r)) for r in rows)


EXPORTERS["csv"] = to_csv
EOF
  ca "Add CSV export"
  cat >> exporter.py <<'EOF'


def to_json(rows):
    import json
    return json.dumps(rows)


EXPORTERS["json"] = to_json
EOF
  ca "Add JSON export"
  put test_exporter.py <<'EOF'
from exporter import EXPORTERS

assert EXPORTERS["csv"]([[1, 2]]) == "1,2"
assert EXPORTERS["json"]([[1, 2]]) == "[[1, 2]]"
print("OK")
EOF
  ca "Add export tests"

  git switch -q -c experiment
  put parallel.py <<'EOF'
"""Experiment: export in parallel with a thread pool."""
from concurrent.futures import ThreadPoolExecutor
EOF
  ca "Experiment: parallel export" "you-earlier"
  put BENCHMARK.md <<'EOF'
# Benchmark notes
- parallel export: 3.1x faster on 10k rows
EOF
  ca "Experiment: benchmark notes" "you-earlier"
  git switch -q main
}

# ---------------------------------------------------------------- ex06
build_ex06() {
  local r="$SANDBOX/ex06-interactive"; new_repo "$r"; cd "$r"

  put README.md <<'EOF'
# Search service
EOF
  ca "Initial search service"

  # ---- Part A: a messy branch to clean up
  git switch -q -c feature/search
  put index.py <<'EOF'
def bulid_index(docs):
    index = {}
    for doc_id, text in docs.items():
        for word in text.lower().split():
            index.setdefault(word, set()).add(doc_id)
    return index
EOF
  ca "Add search index" "search-dev"
  put query.py <<'EOF'
def parse(q):
    return q.split()
EOF
  ca "wip" "search-dev"
  put index.py <<'EOF'
def build_index(docs):
    index = {}
    for doc_id, text in docs.items():
        for word in text.lower().split():
            index.setdefault(word, set()).add(doc_id)
    return index
EOF
  ca "fix typo in index" "search-dev"
  put query.py <<'EOF'
def parse(q):
    print("DEBUG", q)
    return q.split()
EOF
  ca "WIP debug print" "search-dev"
  put query.py <<'EOF'
def parse(q):
    print("DEBUG", q)
    return [w for w in q.lower().strip().split() if w]
EOF
  ca "Add query parser" "search-dev"
  put query.py <<'EOF'
def parse(q):
    return [w for w in q.lower().strip().split() if w]
EOF
  ca "Remove debug print" "search-dev"
  put index.py <<'EOF'
def build_index(docs):
    """Map each lower-cased word to the set of doc ids containing it."""
    index = {}
    for doc_id, text in docs.items():
        for word in text.lower().split():
            index.setdefault(word, set()).add(doc_id)
    return index
EOF
  ca "fixup! Add search index" "search-dev"
  put test_search.py <<'EOF'
from index import build_index
from query import parse

idx = build_index({1: "Git is fun", 2: "rebase is powerful"})
assert idx["is"] == {1, 2}
assert parse("  Rebase  IS ") == ["rebase", "is"]
print("OK")
EOF
  ca "add tests" "search-dev"
  git rev-parse 'HEAD^{tree}' > "$(meta search-tree)"
  git rev-parse HEAD > "$(meta search-original-tip)"

  # ---- Part B: a teammate's botched interactive rebase
  git switch -q -c feature/export main
  put exporters/base.py <<'EOF'
class Exporter:
    def export(self, rows):
        raise NotImplementedError
EOF
  ca "Add exporter base" "teammate"
  local b; b=$(git rev-parse HEAD)
  put exporters/csv_exporter.py <<'EOF'
from exporters.base import Exporter


class CsvExporter(Exporter):
    def export(self, rows):
        return "\n".join(",".join(map(str, r)) for r in rows)
EOF
  ca "Add CSV exporter" "teammate"
  local csv; csv=$(git rev-parse HEAD)
  put exporters/json_exporter.py <<'EOF'
import json

from exporters.base import Exporter


class JsonExporter(Exporter):
    def export(self, rows):
        return json.dumps(rows)
EOF
  ca "Add JSON exporter" "teammate"
  put exporters/xml_exporter.py <<'EOF'
from exporters.base import Exporter


class XmlExporter(Exporter):
    def export(self, rows):
        return "<rows>" + "".join(f"<row>{r}</row>" for r in rows) + "</rows>"
EOF
  ca "Add XML exporter" "teammate"
  local xml; xml=$(git rev-parse HEAD)

  # the botch: JSON commit dropped, XML squashed into CSV
  local todo; todo="$(meta botched-todo)"
  printf 'pick %s\npick %s\nsquash %s\n' "$b" "$csv" "$xml" > "$todo"
  GIT_COMMITTER_NAME=teammate GIT_COMMITTER_EMAIL=teammate@example.invalid \
  GIT_AUTHOR_NAME=teammate GIT_AUTHOR_EMAIL=teammate@example.invalid \
  GIT_SEQUENCE_EDITOR="cp '$todo'" GIT_EDITOR=true \
    git rebase -q -i main >/dev/null 2>&1
  rm -f "$todo"

  git switch -q main
}

# ---------------------------------------------------------------- ex07
build_ex07() {
  local r="$SANDBOX/ex07-onto" o="$SANDBOX/ex07-origin.git"
  new_bare "$o"; new_repo "$r"; cd "$r"
  git remote add origin "$o"

  put app.py <<'EOF'
def main():
    print("shop app")
EOF
  ca "Initial app"

  git switch -q -c feature/legacy-ui
  put ui/theme.css <<'EOF'
body { font-family: "Comic Sans MS"; background: #ff00ff; }
EOF
  ca "Legacy UI: old theme" "ui-team"
  put ui/layout.html <<'EOF'
<table><tr><td>layout from 2009</td></tr></table>
EOF
  ca "Legacy UI: old layout" "ui-team"

  # mistake: payments was branched from legacy-ui instead of main
  git switch -q -c feature/payments
  put payments/model.py <<'EOF'
class Payment:
    def __init__(self, amount, currency="INR"):
        self.amount = amount
        self.currency = currency
EOF
  ca "Add payment model" "payments-dev"
  put payments/api.py <<'EOF'
from payments.model import Payment


def create_payment(amount):
    return Payment(amount)
EOF
  ca "Add payment API" "payments-dev"

  git switch -q main
  put logging_setup.py <<'EOF'
import logging

logging.basicConfig(level=logging.INFO)
EOF
  ca "Add logging"

  git push -q -u origin main feature/legacy-ui feature/payments 2>/dev/null

  # helper that simulates a colleague pushing to the shared branch
  put "$SANDBOX/ex07-colleague-push.sh" <<'EOF'
#!/usr/bin/env bash
# Simulates a colleague pushing a commit to origin/feature/payments.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
origin="$here/ex07-origin.git"
if git --git-dir="$origin" log --format=%s feature/payments | grep -qx "Add payment validation"; then
  echo "The colleague has already pushed. Nothing to do."; exit 0
fi
tmp="$(mktemp -d)"
git clone -q "$origin" "$tmp/colleague"
cd "$tmp/colleague"
git switch -q feature/payments
cat > payments/validation.py <<'PY'
def validate(amount):
    if amount <= 0:
        raise ValueError("amount must be positive")
    return True
PY
git add -A
GIT_AUTHOR_NAME=colleague GIT_AUTHOR_EMAIL=colleague@example.invalid \
GIT_COMMITTER_NAME=colleague GIT_COMMITTER_EMAIL=colleague@example.invalid \
  git commit -q -m "Add payment validation"
git push -q origin feature/payments
cd / && rm -rf "$tmp"
echo "colleague: pushed 'Add payment validation' to origin/feature/payments"
EOF
  chmod +x "$SANDBOX/ex07-colleague-push.sh"
}

# ---------------------------------------------------------------- ex08
build_ex08() {
  local r="$SANDBOX/ex08-strategies"; new_repo "$r"; cd "$r"

  put notifier.py <<'EOF'
CHANNELS = {}


def notify(channel, msg):
    return CHANNELS[channel](msg)
EOF
  put LICENSE <<'EOF'
MIT License - Copyright (c) the CCE 5051 lab
EOF
  ca "Initial notifier"

  git switch -q -c feature/notifications
  put channels/email.py <<'EOF'
def send_email(msg):
    return f"EMAIL: {msg}"
EOF
  ca "Add email channel" "notify-dev"
  put channels/sms.py <<'EOF'
def send_sms(msg):
    return f"SMS: {msg[:160]}"
EOF
  ca "Add SMS channel" "notify-dev"
  put docs/notifications.md <<'EOF'
# Notifications
Email and SMS channels are available.
EOF
  ca "Add notification docs" "notify-dev"

  git switch -q main
  put LICENSE <<'EOF'
MIT License - Copyright (c) the CCE 5051 lab and contributors
EOF
  ca "Update license holder"
}

# ---------------------------------------------------------------- ex09
build_ex09() {
  local r="$SANDBOX/ex09-agents-hub"
  # remove any old worktrees from a previous run
  rm -rf "$SANDBOX"/ex09-wt-*
  new_repo "$r"; cd "$r"

  put config.py <<'EOF'
APP_NAME = "agents-hub"
TIMEOUT_SECONDS = 10
EOF
  put tests.py <<'EOF'
"""Run with: python3 tests.py"""
import importlib
import os

checked = []
for mod in ("auth", "search", "billing"):
    if os.path.exists(f"{mod}.py"):
        importlib.import_module(mod).selftest()
        checked.append(mod)
print("OK - modules checked:", ", ".join(checked) or "none")
EOF
  put CHANGELOG.md <<'EOF'
# Changelog

## Unreleased

## 1.0.0
- Initial release
EOF
  ca "Initial agents-hub"
  local base; base=$(git rev-parse HEAD)

  # agent 1: auth (will conflict with main's timeout change)
  git switch -q -c agent/auth
  put config.py <<'EOF'
APP_NAME = "agents-hub"
TIMEOUT_SECONDS = 10
SESSION_TTL_MINUTES = 15
EOF
  ca "Add session TTL setting" "agent-auth"
  put auth.py <<'EOF'
import config


def session_ttl_seconds():
    return config.SESSION_TTL_MINUTES * 60


def selftest():
    assert session_ttl_seconds() == 900
EOF
  ca "Add auth module" "agent-auth"

  # agent 3: billing - WRONG BASE (branched from agent/auth, not main)
  git switch -q -c agent/billing
  put billing.py <<'EOF'
def invoice_total(lines):
    return sum(qty * price for qty, price in lines)
EOF
  ca "Add invoice model" "agent-billing"
  cat >> billing.py <<'EOF'


def selftest():
    assert invoice_total([(2, 5), (1, 3)]) == 13
EOF
  ca "Add billing selftest" "agent-billing"

  # agent 2: search - messy WIP history
  git switch -q -c agent/search "$base"
  put search.py <<'EOF'
def search(items, term):
    return [i for i in items if term in i]
EOF
  ca "wip search" "agent-search"
  put search.py <<'EOF'
def search(items, term):
    print("tmp", items, term)
    return [i for i in items if term in i]
EOF
  ca "tmp debug" "agent-search"
  put search.py <<'EOF'
def search(items, term):
    term = term.lower()
    return [i for i in items if term in i.lower()]
EOF
  ca "search works??" "agent-search"
  cat >> search.py <<'EOF'


def selftest():
    assert search(["Git", "rebase", "WorkTree"], "tree") == ["WorkTree"]
EOF
  ca "fixup! wip search" "agent-search"

  # meanwhile on main
  git switch -q main
  put config.py <<'EOF'
APP_NAME = "agents-hub"
TIMEOUT_SECONDS = 30
EOF
  put tests.py <<'EOF'
"""Run with: python3 tests.py"""
import importlib
import os

import config

assert config.TIMEOUT_SECONDS == 30, "main's timeout (30) must be kept"

checked = []
for mod in ("auth", "search", "billing"):
    if os.path.exists(f"{mod}.py"):
        importlib.import_module(mod).selftest()
        checked.append(mod)
print("OK - modules checked:", ", ".join(checked) or "none")
EOF
  ca "Raise default timeout to 30s"
  git rev-parse agent/auth > "$(meta auth-original-tip)"
}

# ---------------------------------------------------------------- main
check_git

FORCE=0; WANT=()
for a in "$@"; do
  case "$a" in
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    ex0[2-9]) WANT+=("$a") ;;
    *) die "unknown argument '$a' (expected ex02..ex09 or --force)" ;;
  esac
done

if (( ${#WANT[@]} == 0 )); then
  if [[ -d "$SANDBOX" && $FORCE -eq 0 ]]; then
    die "$SANDBOX already exists. Rebuild one scenario with e.g. '$0 ex05', or everything with '$0 --force'."
  fi
  WANT=("${ALL[@]}")
  rm -rf "$SANDBOX"
fi

mkdir -p "$SANDBOX"
for ex in "${WANT[@]}"; do
  ( "build_$ex" )
  echo "  built $ex"
done

cat <<EOF

Sandbox ready: $SANDBOX
$(ls -1 "$SANDBOX" | sed 's/^/  /')

Exercise 1 is built by hand inside: $SANDBOX/ex01-handmade
Check your work any time with:  ./scripts/check.sh <exNN|all>
EOF
