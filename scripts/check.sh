#!/usr/bin/env bash
# CCE 5051 · Lab 01 · Advanced Git — self-check
#
#   ./scripts/check.sh ex05          # check one exercise
#   ./scripts/check.sh all           # check every exercise
#   ./scripts/check.sh evidence      # check the evidence tasks in THIS repo
#   ./scripts/check.sh summary       # look for unfilled parts of LAB01-SUMMARY.md
#
# Paste the output into LAB01-SUMMARY.md where asked.
# Passing checks are a sanity check, not a grade.
set -u   # no pipefail: "cmd | grep -q" must not fail on SIGPIPE

SANDBOX="${LAB_SANDBOX:-$HOME/cce5051-lab01-sandbox}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0; FAIL=0

ok() {   # ok "description" 'shell condition'
  if eval "$2" >/dev/null 2>&1; then
    printf '  [PASS] %s\n' "$1"; PASS=$((PASS + 1))
  else
    printf '  [FAIL] %s\n' "$1"; FAIL=$((FAIL + 1))
  fi
}

enter() {
  echo "== $1"
  if [[ ! -d "$2" ]]; then
    printf '  [FAIL] %s does not exist (run setup-scenarios.sh?)\n' "$2"; FAIL=$((FAIL + 1)); return 1
  fi
  cd "$2" || return 1
}

# helpers used inside conditions --------------------------------------------
gd() { git rev-parse --absolute-git-dir; }
meta() { cat "$(gd)/cce5051/$1"; }
clean() { [[ -z "$(git status --porcelain)" ]]; }
idle() {   # no merge / rebase / revert in progress
  local d; d="$(gd)"
  [[ ! -e "$d/MERGE_HEAD" && ! -d "$d/rebase-merge" && ! -d "$d/rebase-apply" && ! -e "$d/REVERT_HEAD" ]]
}
no_markers() { ! git grep -qE '^(<<<<<<<|>>>>>>>)( |$)' "${1:-HEAD}" --; }
subjects() { git log --reverse --format=%s "$1"; }
is_ancestor() { git merge-base --is-ancestor "$1" "$2"; }
count() { git rev-list --count "$1"; }
has_ref() { git rev-parse -q --verify "$1" >/dev/null; }
# run python against the files of a revision, without touching the working tree
py_at() {   # py_at <rev> <python code>
  local tmp rc; tmp="$(mktemp -d)"
  git archive "$1" | tar -x -C "$tmp"
  (cd "$tmp" && python3 -c "$2"); rc=$?
  rm -rf "$tmp"; return $rc
}
# a merge commit in <rev>'s history whose two sides both changed the same file
conflicting_merge() {   # conflicting_merge <rev> [path]
  local m p1 p2 base both
  for m in $(git rev-list --merges "$1"); do
    p1=$(git rev-parse "$m^1"); p2=$(git rev-parse "$m^2")
    base=$(git merge-base "$p1" "$p2") || continue
    both=$(comm -12 <(git diff --name-only "$base" "$p1" -- ${2:+"$2"} | sort) \
                    <(git diff --name-only "$base" "$p2" -- ${2:+"$2"} | sort))
    [[ -n "$both" ]] && return 0
  done
  return 1
}

# ---------------------------------------------------------------- checks
check_ex01() {
  enter "ex01 · hand-made merge conflict" "$SANDBOX/ex01-handmade" || return
  ok "main has a merge commit where both sides changed the same file" 'conflicting_merge main'
  ok "no conflict markers left on main" 'no_markers main'
  ok "no merge in progress and working tree clean" 'idle && clean'
}

check_ex02() {
  enter "ex02 · multi-file conflicts" "$SANDBOX/ex02-multi-conflict" || return
  ok "main tip is a merge of feature/tax" '[[ $(git rev-parse main^2) == $(meta tax-tip) ]]'
  ok "no conflict markers on main" 'no_markers main'
  ok "no merge in progress and working tree clean" 'idle && clean'
  ok "test_inventory.py passes" 'py_at main "import runpy; runpy.run_path(\"test_inventory.py\", run_name=\"__main__\")"'
  ok "both test_discount and test_tax kept" 'git grep -q "def test_discount" main -- test_inventory.py && git grep -q "def test_tax" main -- test_inventory.py'
  ok "discount AND tax both applied (100, -10%, +18% = 106.2)" \
     'py_at main "from inventory import total_value as t; assert abs(t([(100,1)], discount_pct=10, tax_pct=18) - 106.2) < 1e-9"'
  ok "config.ini: currency = INR (main) and threshold = 3 (tax team)" \
     'git show main:config.ini | grep -qx "currency = INR" && git show main:config.ini | grep -qx "low_stock_threshold = 3"'
  ok "README keeps both the Discounts and Tax sections" \
     'git show main:README.md | grep -q "^## Discounts" && git show main:README.md | grep -q "^## Tax"'
}

check_ex03() {
  enter "ex03 · rebase with repeated conflicts" "$SANDBOX/ex03-rebase-conflicts" || return
  local b=feature/report-polish
  ok "no rebase in progress" 'idle'
  ok "$b sits directly on top of main" '[[ $(git merge-base main $b) == $(git rev-parse main) ]]'
  ok "$b has exactly 3 commits, none of them merges" '[[ $(count main..$b) == 3 && $(git rev-list --merges --count main..$b) == 0 ]]'
  ok "commit subjects preserved in order" \
     '[[ "$(subjects main..$b)" == "$(printf "Add period to header\nAdd row summary\nAdd page count to footer")" ]]'
  ok "header keeps main's title AND the new period" \
     'py_at $b "import report; h = report.header(\"Q1\"); assert \"Monthly Sales Report\" in h and \"Q1\" in h"'
  ok "footer keeps main's v2 AND the page count" \
     'py_at $b "import report; f = report.footer(3); assert \"v2\" in f and \"3\" in f"'
  ok "no conflict markers" 'no_markers $b'
}

check_ex04() {
  enter "ex04 · reset vs revert" "$SANDBOX/ex04-undo" || return
  local pushed; pushed="$(meta pushed-tip)"
  ok "shared history was not rewritten (old origin tip is an ancestor of main)" 'is_ancestor $pushed main'
  ok "origin has your main (pushed without force)" \
     '[[ $(git --git-dir=../ex04-origin.git rev-parse main) == $(git rev-parse main) ]]'
  ok "exactly two new commits: the config loader and the revert" \
     '[[ "$(subjects $pushed..main | sort)" == "$(printf "%s\n" "Add config loader" "Revert \"Introduce shouting bug\"" | sort)" ]]'
  ok "debug_hooks.py is gone from main" '! git cat-file -e main:debug_hooks.py'
  ok "config_loader.py has the complete (part 2) content" 'git show main:config_loader.py | grep -q DEFAULTS'
  ok "greet() is fixed" 'py_at main "from greet import greet; assert greet(\"Ada\") == \"Hello, Ada!\""'
  ok "working tree clean" 'idle && clean'
}

check_ex05() {
  enter "ex05 · disaster recovery with reflog" "$SANDBOX/ex05-disaster" || return
  ok "you actually ran the disaster (reset --hard HEAD~3 is in the reflog)" \
     'git reflog --format=%gs HEAD | grep -q "^reset: moving to HEAD~3"'
  ok "main is back at 'Add export tests'" '[[ "$(git log -1 --format=%s main)" == "Add export tests" ]]'
  ok "main has all four original commits" '[[ $(count main) == 4 ]]'
  ok "experiment branch restored (2 commits on top of main)" \
     'has_ref experiment && [[ $(count main..experiment) == 2 ]] && is_ancestor main experiment'
  ok "experiment tip is 'Experiment: benchmark notes'" \
     '[[ "$(git log -1 --format=%s experiment)" == "Experiment: benchmark notes" ]]'
  ok "experiment was deleted and re-created (new reflog)" \
     '! git reflog show experiment --format=%gs | grep -q "^commit:"'
}

check_ex06() {
  enter "ex06 · interactive rebase" "$SANDBOX/ex06-interactive" || return
  local s=feature/search e=feature/export
  ok "no rebase in progress" 'idle'
  ok "A: $s is exactly 3 commits on top of main" \
     'is_ancestor main $s && [[ $(count main..$s) == 3 ]]'
  ok "A: subjects are 'Add search index', 'Add query parser', 'Add search tests'" \
     '[[ "$(subjects main..$s)" == "$(printf "Add search index\nAdd query parser\nAdd search tests")" ]]'
  ok "A: final tree is identical to the messy original (nothing lost)" \
     '[[ $(git rev-parse "$s^{tree}") == $(meta search-tree) ]]'
  ok "A: commit 1 is only the index, with the typo fixed" \
     '! git cat-file -e $s~2:query.py && git show $s~2:index.py | grep -q "def build_index" && git show $s~2:index.py | grep -q "\"\"\""'
  ok "A: commit 2 adds the finished parser (no DEBUG) and no tests yet" \
     '! git show $s~1:query.py | grep -q DEBUG && ! git cat-file -e $s~1:test_search.py'
  ok "B: $e has the 4 original commits again, in order" \
     '[[ "$(subjects main..$e)" == "$(printf "Add exporter base\nAdd CSV exporter\nAdd JSON exporter\nAdd XML exporter")" ]]'
  ok "B: json_exporter.py is back" 'git cat-file -e $e:exporters/json_exporter.py'
}

check_ex07() {
  enter "ex07 · rebase --onto and --force-with-lease" "$SANDBOX/ex07-onto" || return
  local p=feature/payments
  ok "no rebase in progress" 'idle'
  ok "$p is based on main" 'is_ancestor main $p'
  ok "no Legacy UI commits on $p" '! git log --format=%s main..$p | grep -q "^Legacy UI"'
  ok "$p = model, API, then the colleague's validation" \
     '[[ "$(subjects main..$p)" == "$(printf "Add payment model\nAdd payment API\nAdd payment validation")" ]]'
  ok "origin's $p matches yours (pushed with lease)" \
     '[[ $(git --git-dir=../ex07-origin.git rev-parse $p) == $(git rev-parse $p) ]]'
  ok "the lease rejection really happened (colleague pushed before you)" \
     'git --git-dir=../ex07-origin.git log --format=%an $p | grep -qx colleague'
}

check_ex08() {
  enter "ex08 · merge strategies" "$SANDBOX/ex08-strategies" || return
  local t; t=$(git rev-parse -q --verify "try-noff^{tree}")
  ok "branches try-ff, try-noff and try-squash exist" 'has_ref try-ff && has_ref try-noff && has_ref try-squash'
  ok "all three end with the identical tree" \
     '[[ -n "$t" && $(git rev-parse "try-ff^{tree}") == $t && $(git rev-parse "try-squash^{tree}") == $t ]]'
  ok "try-ff: 3 linear commits on main, no merge commit" \
     '[[ $(count main..try-ff) == 3 && $(git rev-list --merges --count main..try-ff) == 0 ]]'
  ok "try-noff: tip is a merge whose first parent is main" \
     '[[ $(git rev-list --parents -n1 try-noff | wc -w) -eq 3 && $(git rev-parse try-noff^1) == $(git rev-parse main) ]]'
  ok "try-squash: exactly one ordinary commit on top of main" \
     '[[ $(count main..try-squash) == 1 && $(git rev-list --parents -n1 try-squash | wc -w) -eq 2 ]]'
  ok "main itself was left untouched" '[[ "$(git log -1 --format=%s main)" == "Update license holder" ]]'
}

check_ex09() {
  enter "ex09 · capstone: worktrees & parallel agents" "$SANDBOX/ex09-agents-hub" || return
  ok "no merge/rebase in progress, tree clean" 'idle && clean'
  ok "only the main worktree remains (others removed and pruned)" '[[ $(git worktree list | wc -l) -eq 1 ]]'
  ok "no agent/* branches left" '[[ -z "$(git branch --list "agent/*")" ]]'
  ok "auth.py, search.py and billing.py are on main" \
     'git cat-file -e main:auth.py && git cat-file -e main:search.py && git cat-file -e main:billing.py'
  ok "tests.py passes on main (TIMEOUT 30 kept, all selftests run)" \
     'py_at main "import runpy; runpy.run_path(\"tests.py\")"'
  ok "config.py has TIMEOUT_SECONDS = 30 and SESSION_TTL_MINUTES = 15" \
     'git show main:config.py | grep -qx "TIMEOUT_SECONDS = 30" && git show main:config.py | grep -qx "SESSION_TTL_MINUTES = 15"'
  ok "no wip / tmp / fixup! / ?? commit subjects on main" \
     '! git log --format=%s main | grep -qiE "^(wip|tmp|fixup!|squash!)|\?\?"'
  ok "auth commits are not duplicated (billing's wrong base was fixed)" \
     '[[ $(git log --format=%s main | grep -cx "Add auth module") -eq 1 && $(git log --format=%s main | grep -cx "Add session TTL setting") -eq 1 ]]'
  ok "CHANGELOG has an Unreleased entry for auth, search and billing" \
     'c=$(git show main:CHANGELOG.md | sed -n "/^## Unreleased/,/^## 1.0.0/p"); grep -qi auth <<<"$c" && grep -qi search <<<"$c" && grep -qi billing <<<"$c"'
  ok "CHANGELOG entries were written by you, not an agent" \
     'git log --format=%an main -- CHANGELOG.md | grep -qv -E "^(lab-bot|agent-)"'
  ok "no conflict markers on main" 'no_markers main'
}

check_evidence() {
  enter "evidence · your submission repo" "$REPO_ROOT" || return
  git fetch -q origin 2>/dev/null
  local b; b="$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || echo origin/main)"
  echo "  (checking $b. Did you push, and pull after merging the PR?)"
  ok "E1: a merge on $b where both sides edited evidence/conflict.md" "conflicting_merge $b evidence/conflict.md"
  ok "E1: the strategy line was changed from TBD" "! git show $b:evidence/conflict.md | grep -q 'strategy: TBD'"
  ok "E2: evidence/strategy.md exists on $b" "git cat-file -e $b:evidence/strategy.md"
  # all three of GitHub's merge buttons commit as GitHub <noreply@github.com>.
  # Exclude the root commit: "Use this template" also creates it as GitHub.
  ok "E2: a pull request was merged on GitHub" \
     "git log --format=%ce $b --not \$(git rev-list --max-parents=0 $b) | grep -qx noreply@github.com"
  ok "no conflict markers in the repo" "no_markers $b"
}

check_summary() {
  enter "summary · LAB01-SUMMARY.md" "$REPO_ROOT" || return
  local f=LAB01-SUMMARY.md
  ok "$f exists" '[[ -f $f ]]'
  ok "no TODO placeholders left" '! grep -q "TODO" $f'
  ok "repository URL filled in" 'grep -qE "^- \*\*Repository:\*\* https://github.com/" $f'
  ok "AI-assistance declaration filled in" '! grep -q "<yes/no" $f'
}

# ---------------------------------------------------------------- main
[[ $# -eq 0 ]] && { sed -n '2,9p' "$0"; exit 1; }
targets=("$@")
[[ "$1" == all ]] && targets=(ex01 ex02 ex03 ex04 ex05 ex06 ex07 ex08 ex09)
tally="$(mktemp)"
for t in "${targets[@]}"; do
  case "$t" in
    # each check runs in a subshell (it cd's around); counts come back via $tally
    ex0[1-9]|evidence|summary) ( PASS=0; FAIL=0; "check_$t"; echo "$PASS $FAIL" > "$tally" ) ;;
    *) echo "unknown target '$t'"; rm -f "$tally"; exit 1 ;;
  esac
  read -r p f < "$tally"
  PASS=$((PASS + p)); FAIL=$((FAIL + f))
done
rm -f "$tally"
echo
echo "Result: $PASS passed, $FAIL failed  (git $(git --version | awk '{print $3}'))"
[[ $FAIL -eq 0 ]]
