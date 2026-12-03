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
- **Final commit:** Name,rollno and git repo initialisation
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

```text
TODO
```

**My final `total_value`:**

```python
TODO
```

**Why side-picking would have been wrong for `config.ini`:** TODO

**`git lg` after the merge and `./scripts/check.sh ex02`:**

```text
TODO
```

## Exercise 3 · Rebase with repeated conflicts

**Where the rebase stopped, and why commit B didn't:** TODO

**What *ours* / *theirs* meant at stop 1:** TODO

**`git range-diff main ORIG_HEAD HEAD`:**

```text
TODO
```

**Meaning of the `=` and `!` lines:** TODO

## Exercise 4 · Reset vs revert

| Mode | What it did in this exercise |
|---|---|
| `--soft` | TODO |
| `--mixed` | TODO |
| `--hard` | TODO |

**Why the bug fix had to be a revert:** TODO

**Final `git lg`:**

```text
TODO
```

## Exercise 5 · Disaster recovery with reflog

**The reflog I used (lines I relied on marked with `<==`):**

```text
TODO
```

**Recovery commands:**

```bash
TODO
```

**Why the deleted branch was still recoverable:** TODO

**One loss the reflog cannot recover:** TODO

## Exercise 6 · Interactive rebase

**Part A: the todo list I used:**

```text
TODO
```

**Before / after `git log --oneline main..` and the tree ids:**

```text
TODO
```

**Why equal tree ids matter:** TODO

**Part B: reflog line and command used:** TODO

**When I'd use `squash` instead of `fixup`:** TODO

## Exercise 7 · `rebase --onto` & `--force-with-lease`

**`git lg` before and after `--onto`:**

```text
TODO
```

**The `--force-with-lease` rejection message:**

```text
TODO
```

**What `--force` would have destroyed:** TODO

## Exercise 8 · Merge vs rebase strategies

**Graph of try-noff / try-squash / try-ff:**

```text
TODO
```

| Strategy | History shape | Keeps individual commits? | Easy to revert a whole feature? |
|---|---|---|---|
| Merge commit (`--no-ff`) | TODO | TODO | TODO |
| Rebase + fast-forward | TODO | TODO | TODO |
| Squash | TODO | TODO | TODO |

## Exercise 9 · Capstone: worktrees & parallel agents

**`git worktree list` with all four worktrees, and the "already used by worktree" error:**

```text
TODO
```

**Strategy I chose to integrate the agents' work, and why:** TODO

**Billing's wrong base: what goes wrong and how I fixed it:** TODO

**Final `git lg` of main:**

```text
TODO
```

## Evidence tasks

- **E1 merge commit (hash):** TODO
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
