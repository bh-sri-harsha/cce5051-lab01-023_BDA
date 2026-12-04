# Lab 01 · Advanced Git: Summary

<!--
How to fill this in
- Replace every TODO. `./scripts/check.sh summary` lists any you missed.
- Paste REAL output from your terminal inside ```text blocks. Trim long output, but don't edit it.
- "What happened and why" must be in your own words: 2–5 sentences that explain, not describe.
-->

- **Name:** B Sri Harsha
- **ID:** BDA_023
- **Repository:** https://github.com/bh-sri-harsha/cce5051-lab01-023_BDA.git
- **Final commit:** Exercise 6 - Part A - 0385ba98fd3336ea89b1d270fb9e13130f37c1ea
- **Git version:** 2.56

---

## Exercise 1 · Anatomy of a conflict

**Conflicted `team.md` (with diff3 markers):**

```
cat team.md
# Team

<<<<<<< HEAD
Lead: Ravi
||||||| d2bb1c9
Lead: TBD
=======
Lead: Asha
>>>>>>> feature/lead
Repo: cce5051

```

**What base / ours / theirs represented here:**  
BASE, OURS, and THEIRS represent the three versions of a file compared during a merge or rebase conflict. In the example we are working on:

BASE refers to the git stage :1:<file> which is the COMMON BRANCH - what the file looked like before either branch made changes
OURS refers to the git stage :2:<file> which is the CURRENT BRANCH - the version you have checked out right now 
THEIRS refers to the git stage :3:<file> which is the INCOMING branch — the version from the branch you are merging or cherry-picking in.


**What `git merge --abort` restored and why it was safe:**

1. What git merge --abort Restored

• Working Directory Files: Removed all conflict markers (<<<<<<<, |||||||, =======, >>>>>>>) and reverted any partially merged files back to their pre-merge contents.
• Staging Area (Index): Cleared any auto-merged files that Git had staged during the merge attempt, returning the index to match HEAD.
• Repository State (MERGE_HEAD): Deleted the temporary .git/MERGE_HEAD and .git/MERGE_MSG files so Git is no longer in a "merging" state.

2. Why It Was Safe

• No History Was Rewritten: A conflicted merge pauses before creating a merge commit, so HEAD never moved and no commits were lost.

## Exercise 2 · Multi-file conflicts

**The `inventory.py` conflict as Git showed it:**

```python
<<<<<<< HEAD
def total_value(items, discount_pct=0):
    """Return the total value of (price, qty) items after a percentage discount."""
    subtotal = sum(line_total(p, q) for p, q in items)
    return round(subtotal * (100 - discount_pct) / 100, 2)
||||||| 4920ff2
def total_value(items):
    """Return the total value of (price, qty) items."""
    return sum(line_total(p, q) for p, q in items)
=======
def total_value(items, tax_pct=0):
    """Return the total value of (price, qty) items including sales tax."""
    subtotal = sum(line_total(p, q) for p, q in items)
    return round(subtotal * (100 + tax_pct) / 100, 2)
>>>>>>> feature/tax
```
```
python3 test_inventory.py
  File "/home/msis/cce5051-lab01-sandbox/ex02-multi-conflict/test_inventory.py", line 14
    ||||||| 4920ff2
               ^
SyntaxError: invalid decimal literal

```

**My final `total_value`:**

```python
def total_value(items, discount_pct=0, tax_pct=0):
    """Return the total value of (price, qty) items after discount and sales tax."""
    subtotal = sum(line_total(p, q) for p, q in items)
    discounted = subtotal * (100 - discount_pct) / 100
    return round(discounted * (100 + tax_pct) / 100, 2)
```

**Why side-picking would have been wrong for `config.ini`:** 

Both branches modified different keys inside the same [store] block (main changed currency to INR, while feature/tax changed low_stock_threshold to 3). Side-picking (--ours or --theirs) operates at the whole-file level, so choosing --ours would have kept currency = INR but silently discarded the tax team's low_stock_threshold = 3 update (reverting it to 5), whereas choosing --theirs would have kept low_stock_threshold = 3 but overwritten currency = INR with EUR. Resolving the conflict manually was required to preserve both independent configuration changes.

**`git lg` after the merge and `./scripts/check.sh ex02`:**

```
~/cce5051-lab01-sandbox/ex02-multi-conflict$ git lg
*   44e3b4e (HEAD -> main) Merge branch 'feature/tax'
|\  
| * a1b1c94 (feature/tax) Add sales tax support
* | 7991d1f Add percentage discount support
|/  
* 4920ff2 Initial inventory module

```

## Exercise 3 · Rebase with repeated conflicts

**Where the rebase stopped, and why commit B didn't:** 

• Stop 1 (Commit A — 69aab5d, "Add period to header"): The rebase stopped here first because 69aab5d modified the report header line, which conflicted with main's commit 88135c2 ("Rename report title") that edited the exact same header line.

• Why Commit B (b2cc98e, "Add row summary") didn't conflict: Commit B modifies the body/row summary section of report.py, which neither main (88135c2, fcda804) nor the earlier commit touched, so Git can apply it cleanly without conflict.

**What *ours* / *theirs* meant at stop 1:** 

During a rebase, Git first checks out the target base (main at fcda804) and then replays the feature branch's commits on top of it one by one—which reverses the usual merge labels:

• OURS (HEAD / fcda804): Represents the upstream main branch (including 88135c2, "Rename report title"), because Git temporarily detached HEAD onto main before applying the patches.
• THEIRS (69aab5d): Represents the commit from feature/report-polish ("Add period to header") currently being replayed onto main.

**`git range-diff main ORIG_HEAD HEAD`:**

```
git range-diff main ORIG_HEAD HEAD
1:  69aab5d ! 1:  fc29536 Add period to header
    @@ report.py
      
      
     -def header():
    --    return "Monthly Report"
    +-    return "Monthly Sales Report"
     +def header(period):
    -+    return f"Monthly Report - {period}"
    ++    return f"Monthly Sales Report - {period}"
      
      
      def body(rows):
2:  b2cc98e = 2:  2948e21 Add row summary
3:  8800784 ! 3:  0773a2d Add page count to footer
    @@ report.py: def body(rows):
      
      
     -def footer():
    --    return "Generated by reportgen"
    +-    return "Generated by reportgen v2"
     +def footer(pages=1):
    -+    return f"Generated by reportgen - {pages} page(s)"

```

**Meaning of the `=` and `!` lines:** 

= (Unchanged patch): The commit's diff is identical before and after the rebase; only its commit hash changed (b2cc98e → 2948e21) because it was replayed onto a new parent commit. Add row summary applied cleanly with no conflicts.

! (Modified patch): The commit's diff changed during the rebase because a merge conflict had to be resolved manually to integrate main's updates:

    Change 1 : Add period to header (69aab5d → fc29536) was updated to keep main's renamed "Monthly Sales Report" title while adding the period parameter.

    Change 2 : Add page count to footer (8800784 → 0773a2d) was updated to keep main's "reportgen v2" string while adding the pages parameter.

## Exercise 4 · Reset vs revert

| Mode | What it did in this exercise |
| :--- | :--- |
| `--soft` | Used (`git reset --soft HEAD~2`) to move `HEAD` back two commits while keeping the combined `config_loader.py` changes staged, allowing `part 1` and `part 2` to be squashed into a single commit (`a49e0cf Add config loader`). |
| `--mixed` | Used (`git reset --mixed HEAD~1`) to drop the unpushed `Tmp: debug logging` commit (`3d6d533`) and unstage `debug_hooks.py`, leaving it as an untracked file in the working tree so it could be safely inspected and removed with `rm`. |
| `--hard` | Not used in this exercise; it would have reset `HEAD`, the staging area, and the working directory together, immediately discarding file changes without a chance to inspect or re-commit them. |

**Why the bug fix had to be a revert:** Commit `a160696` (*Introduce shouting bug*) was already pushed to `origin/main` (shared history). Resetting past it would rewrite published history and require a force-push (`git push --force`), which disrupts collaborators. `git revert a160696` preserved existing history by creating a new commit (`6cf484a`) that undid the bug, allowing a normal `git push` without `--force`.

**Final `git lg`:**

```text
- 6cf484a (HEAD -> main, origin/main) Revert "Introduce shouting bug"
- a49e0cf Add config loader
- 39ac264 Add docs
- a160696 Introduce shouting bug
- 875544b Add farewell module
- 3fa09cd Add greeting module
```

## Exercise 5 · Disaster recovery with reflog

**The reflog I used (lines I relied on marked with `<==`):**

```text
67e3d41 (HEAD -> main) HEAD@{0}: reset: moving to HEAD~3
a0c2e25 HEAD@{1}: checkout: moving from experiment to main    <==
253625e HEAD@{2}: commit: Experiment: benchmark notes         <==
6c8876f HEAD@{3}: commit: Experiment: parallel export
a0c2e25 HEAD@{4}: checkout: moving from main to experiment
a0c2e25 HEAD@{5}: commit: Add export tests
8a9e53a HEAD@{6}: commit: Add JSON export
430033b HEAD@{7}: commit: Add CSV export
67e3d41 (HEAD -> main) HEAD@{8}: commit (initial): Initial exporter skeleton
```

**Recovery commands:**

```bash
git reset --hard a0c2e25
git branch experiment 253625e
```

**Why the deleted branch was still recoverable:** 

git branch -D experiment only deleted the branch pointer, not the underlying commit objects stored in .git/objects. Because those unreachable commits stay in the local repository until Git's garbage collector (git gc) prunes them (after the reflog expiry window, typically 30 days), and git reflog still recorded the tip SHA (253625e), recreating the branch pointer at that SHA restored the entire branch.

**One loss the reflog cannot recover:** 

Uncommitted working-tree changes (or untracked files) discarded by git reset --hard or rm, because the reflog only tracks movements of HEAD and refs between existing commits—never edits that were never committed.

## Exercise 6 · Interactive rebase

**Part A: the todo list I used:**

```text
pick d5ca5ab # Add search index
fixup 952f825 # fixup! Add search index
fixup 83ed699 # wip
fixup 79a79bb # fix typo in index
drop 5885252 # WIP debug print
pick 89cd116 # Add query parser
drop f268358 # Remove debug print
reword b7b02a2 # add tests
```

**Before / after `git log --oneline main..` and the tree ids:**

```text
# Before
b7b02a2 add tests
f268358 Remove debug print
89cd116 Add query parser
5885252 WIP debug print
79a79bb fix typo in index
83ed699 wip
952f825 fixup! Add search index
d5ca5ab Add search index
Tree ID (before): <paste output of `git rev-parse HEAD^{tree}` before rebase>

# After
<paste output of `git log --oneline main..` after rebase>
Tree ID (after): <paste output of `git rev-parse HEAD^{tree}` after rebase>
```

**Why equal tree ids matter:** 

A tree ID (HEAD^{tree}) is a cryptographic hash of the exact snapshot of all files and directories at that commit. Equal tree IDs before and after the interactive rebase prove that only the commit history was rewritten and the final working code is byte-for-byte identical.

**Part B: reflog line and command used:** 
```
# Reflog line relied on
5768679 feature/export@{1}: commit: Add XML exporter

# Recovery command
git reset --hard feature/export@{1}
```

**When I'd use `squash` instead of `fixup`:** 

Use squash when the commit being folded has useful context or details in its commit message that should be combined with the previous commit's message. Use fixup when the folded commit's message is throwaway noise (such as wip or fix typo) and should be discarded in favour of the earlier commit's message.

## Exercise 7 · `rebase --onto` & `--force-with-lease`

**`git lg` before and after `--onto`:**

```
git lg before:

~/cce5051-lab01-sandbox/ex07-onto$ git lg
* 804e1fa (HEAD -> main, origin/main) Add logging
| * c91e6fb (origin/feature/payments, feature/payments) Add payment API
| * aa122cc Add payment model
| * d31cf8f (origin/feature/legacy-ui, feature/legacy-ui) Legacy UI: old layout
| * 06d899b Legacy UI: old theme
|/  
* e7fbc38 Initial app

git lg after `--onto`:

~/cce5051-lab01-sandbox/ex07-onto$ git lg
* 1b9a7b4 (HEAD -> feature/payments) Add payment API
* fa657c9 Add payment model
* 804e1fa (origin/main, main) Add logging
| * c91e6fb (origin/feature/payments) Add payment API
| * aa122cc Add payment model
| * d31cf8f (origin/feature/legacy-ui, feature/legacy-ui) Legacy UI: old layout
| * 06d899b Legacy UI: old theme
|/  
* e7fbc38 Initial app

```

**The `--force-with-lease` rejection message:**

```
git push --force-with-lease origin feature/payments 
To /home/msis/cce5051-lab01-sandbox/ex07-origin.git
 ! [rejected]        feature/payments -> feature/payments (stale info)
error: failed to push some refs to '/home/msis/cce5051-lab01-sandbox/ex07-origin.git'

```

**What `--force` would have destroyed:** 

It would have overwritten `origin/feature/payments` and silently wiped out the colleague's newly pushed commit (`062d915 Add payment validation`), because `--force` blindly replaces the remote branch tip with your local tip without checking if new commits arrived on the remote.

## Exercise 8 · Merge vs rebase strategies

**Graph of try-noff / try-squash / try-ff:**

```
- 6910b35 (try-squash) Add email and SMS notifications
| * 9cf159c (try-ff) Add notification docs
| * ecce35b Add SMS channel
| * 19cc6a5 Add email channel
|/  
| * 113cd41 (try-noff) Merge branch 'feature/notifications' into try-noff
|/| 
| * 8569ff9 (feature/notifications) Add notification docs
| * dbcd878 Add SMS channel
| * 7ded327 Add email channel
- | 0ee5385 (HEAD -> main) Update license holder
|/  
- 7ad2f30 Initial notifier
```

| Strategy | History shape | Keeps individual commits? | Easy to revert a whole feature? |
|---|---|---|---|
| Merge commit (`--no-ff`) | Non-linear (branched graph with a 2-parent merge commit) | Yes — preserves all feature commits (good for `git bisect`) | Yes — single command (`git revert -m 1 <merge-sha>`) |
| Rebase + fast-forward | Strictly linear (no merge commits) | Yes — replays each commit onto `main` (precise `git bisect`) | No — requires reverting multiple commits |
| Squash | Strictly linear (1 commit per feature) | No — collapses all feature commits into one (`git bisect` only points to the whole feature) | Yes — single command (`git revert <squash-sha>`) |

## Exercise 9 · Capstone: worktrees & parallel agents

**`git worktree list` with all four worktrees, and the "already used by worktree" error:**

```
$ git worktree list
/home/msis/cce5051-lab01-sandbox/ex09-agents-hub af1164b [main]
/home/msis/cce5051-lab01-sandbox/ex09-wt-auth    175db2c [agent/auth]
/home/msis/cce5051-lab01-sandbox/ex09-wt-billing 6f3b3ff [agent/billing]
/home/msis/cce5051-lab01-sandbox/ex09-wt-search  9059610 [agent/search]

$ git switch agent/auth
fatal: 'agent/auth' is already used by worktree at '/home/msis/cce5051-lab01-sandbox/ex09-wt-auth
```

**Strategy I chose to integrate the agents' work, and why:** 

I chose rebase + fast-forward (git rebase / git rebase --onto / git rebase -i inside each agent's worktree, then git merge --ff-only on main). This kept main strictly linear, preserved clean atomic commits for precise git bisect, and let me clean up agent/search's messy history and fix agent/billing's base before landing each branch.

**Billing's wrong base: what goes wrong and how I fixed it:** 

agent/billing was branched off the old agent/auth tip (175db2c) instead of main. After agent/auth was rebased onto main, a plain merge or rebase of agent/billing would drag along the old agent/auth commits—duplicating them and re-triggering the config.py conflict. I fixed it by landing agent/auth first, then running git rebase --onto main 175db2c inside ex09-wt-billing to transplant only billing's commits onto the updated main.

**Final `git lg` of main:**

```
- b65c833 (HEAD -> main) Keep TIMEOUT_SECONDS=30 and SESSION_TTL_MINUTES=15 in config.py
- fbc7f10 Document search changes in changelog
- 7b0a541 Add search module.
- 01de0b3 Document billing changes in changelog
- 69950a2 Add billing selftest
- e2051da Add invoice model
- f7d92ac Document auth changes in changelog
- 8cc927a Add auth module
- a2415b8 Add session TTL setting
- af1164b Raise default timeout to 30s
- 039ca14 Initial agents-hub

```

## Evidence tasks

- **E1 merge commit (hash):** 
- **E2 pull request URL and merge button used:** TODO

**`./scripts/check.sh all` and `./scripts/check.sh evidence`:**

```text
TODO
```

---

## Discussion questions

**D1. Merge vs rebase.** A team of 6 developers ships a service several times a week. Which
integration strategy would you recommend for feature branches, and why? What does the team give
up with your choice?

TODO

**D2. The golden rule.** State the golden rule of rebasing in your own words. Describe one
situation where breaking it is acceptable, and what the team must do to make it safe.

TODO

**D3. `--force-with-lease`.** Explain exactly what the "lease" checks, and describe a situation
where even `--force-with-lease` can overwrite a colleague's work.

TODO

**D4. Worktrees and AI agents.** You are running three AI coding agents in parallel on one
repository. Why are worktrees a better fit than three clones? What new risk do they introduce,
and how would you manage it?

TODO

**D5. Recovery.** A teammate says *"I ran `git reset --hard` and lost a day's work"*. What
questions do you ask first, and what will you try, in order?

TODO

---

## Declaration

- **AI assistance used:** <yes/no>  <!-- replace with yes or no -->
- **If yes, which tool and for what:** TODO  <!-- write "n/a" if no -->

I confirm that all command output above was produced in my own terminal, and the explanations are
my own.
